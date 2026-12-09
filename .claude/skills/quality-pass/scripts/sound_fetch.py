#!/usr/bin/env python
"""CC0 の音素材を OpenGameArt から取る。
  sound_fetch.py list <ページURL>                         ライセンスとファイル名・大きさを表示 (取得しない)
  sound_fetch.py get <プロジェクトdir> <ページURL> <ファイル名> <名前>   取得して記録する
終了コード: 0=成功 1=使えない(CC0でない・取れない) 2=使い方
"""
import datetime
import html
import io
import os
import re
import sys
import urllib.request
import zipfile

PAGE = re.compile(r"^https://opengameart\.org/(content|node)/[A-Za-z0-9_\-%.]+$")
FILE = "https://opengameart.org/sites/default/files/"
AUDIO = (".ogg", ".wav", ".mp3")
UA = "godot-lab-sound-fetch/1.0"


def die(msg, code=1):
    print("SOUND|FAIL|" + msg)
    sys.exit(code)


def read(url):
    try:
        req = urllib.request.Request(url, headers={"User-Agent": UA})
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.read()
    except Exception as e:
        die(f"取れない: {url} ({e})")


def parse(page):
    """(ライセンス名の一覧, [(ファイル名, URL, バイト数)])。ライセンスはライセンス欄だけを見る。"""
    lic = re.search(r"field-name-field-art-licenses(.*?)(?=field field-name-|$)", page, re.S)
    names = re.findall(r"license-name'>([^<]+)<", lic.group(1)) if lic else []
    files = []
    for url, size in re.findall(r'<a href="([^"]+)" type="[^"]*length=(\d+)"', page):
        url = html.unescape(url)
        if url.startswith(FILE):
            files.append((url.rsplit("/", 1)[1], url, int(size)))
    return names, files


def check(url):
    if not PAGE.match(url):
        die("使えるのは https://opengameart.org/content/… のページだけ: " + url)
    names, files = parse(read(url).decode("utf-8", "replace"))
    if "CC0" not in [n.strip() for n in names]:
        die(f"CC0 ではない (ライセンス欄: {', '.join(names) or '読めない'}): {url}")
    return files


def save(project, page, fname, url, data, name):
    src = os.path.join(project, "assets_src", "sounds_web")
    out = os.path.join(src, name)
    if os.path.exists(out):
        die("同じ名前がある (上書きしない): " + out)
    if fname.lower().endswith(".zip"):
        try:
            z = zipfile.ZipFile(io.BytesIO(data))
        except zipfile.BadZipFile:
            die("zip が壊れている: " + fname)
        # フォルダ構造は捨てる (zip の外へ書かせない)。音と説明の文書だけ取り出す
        items = []
        for info in z.infolist():
            base = os.path.basename(info.filename)
            if info.is_dir() or base.startswith(".") or not base.lower().endswith(AUDIO + (".txt",)):
                continue
            items.append((base, z.read(info)))
    elif fname.lower().endswith(AUDIO):
        items = [(fname, data)]
    else:
        die("音でも zip でもない: " + fname)
    count = sum(base.lower().endswith(AUDIO) for base, _ in items)
    if not count:
        die("中に音のファイルがない: " + fname)
    os.makedirs(out)
    open(os.path.join(src, ".gdignore"), "a").close()
    for base, body in items:
        with open(os.path.join(out, base), "wb") as f:
            f.write(body)
    log = os.path.join(project, "production", "qa", "assets_web.md")
    os.makedirs(os.path.dirname(log), exist_ok=True)
    with open(log, "a", encoding="utf-8") as f:
        f.write(f"- {datetime.date.today()} {name}: CC0 / {page} / {url} / assets_src/sounds_web/{name}/\n")
    print(f"SOUND|OK|{count} 個を assets_src/sounds_web/{name}/ に保存")


def main(a):
    if len(a) == 2 and a[0] == "list":
        files = check(a[1])
        if not files:
            die("ファイルが見つからない: " + a[1])
        print("SOUND|license|CC0")
        for name, _, size in files:
            print(f"SOUND|file|{name}|{size / 1024:.0f} KB")
    elif len(a) == 5 and a[0] == "get":
        _, project, page, fname, name = a
        if not os.path.isfile(os.path.join(project, "project.godot")):
            die("Godot のプロジェクトではない: " + project, 2)
        if not re.match(r"^[a-z0-9_]+$", name):
            die("名前は小文字・数字・_ だけ: " + name, 2)
        match = [f for f in check(page) if f[0] == fname]
        if not match:
            die("そのファイルはページにない: " + fname)
        save(project, page, fname, match[0][1], read(match[0][1]), name)
    else:
        print(__doc__)
        sys.exit(2)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main(sys.argv[1:])
