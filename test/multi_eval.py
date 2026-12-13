# multi_check.sh の結果から、R-60 / R-61 / R-62 / R-40（2 台）を判定する
import sys, re
host = open(sys.argv[1], encoding="utf-8", errors="replace").read()
join = open(sys.argv[2], encoding="utf-8", errors="replace").read()
def rows(txt, kind):
    out = []
    for m in re.finditer(r"^MP\|\w+\|(\d+)\|%s\|([-\d.]+)\|([-\d.]+)" % kind, txt, re.M):
        out.append((int(m.group(1)), float(m.group(2)), float(m.group(3))))
    return out
own = rows(host, "own"); seen = rows(join, "remote")
maps = re.findall(r"^MAP\|(\w+)\|seed=(\d+)\|count=(\d+)\|sum=([-\d.]+)\|players=(\d+)", host + "\n" + join, re.M)
ok60 = len(maps) == 2 and all(int(m[4]) >= 2 for m in maps)
print("RESULT|R-60|%s|2 台が接続し、お互いの姿がある（人数 %s）" % ("PASS" if ok60 else "FAIL", [m[4] for m in maps]))
ok61 = len(maps) == 2 and maps[0][1:4] == maps[1][1:4]
print("RESULT|R-61b|%s|2 台のマップ: %s" % ("PASS" if ok61 else "FAIL", [m[1:4] for m in maps]))
def interp(t):
    for a, b in zip(own, own[1:]):
        if a[0] <= t <= b[0]:
            k = (t - a[0]) / max(1, b[0] - a[0])
            return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k
    return None
dev = []
for t, x, z in seen:
    p = interp(t)
    if p: dev.append(((p[0] - x) ** 2 + (p[1] - z) ** 2) ** 0.5)
speed = 0
if len(own) > 2:
    walk = [r for r in own]
    dist = ((walk[-1][1] - walk[0][1]) ** 2 + (walk[-1][2] - walk[0][2]) ** 2) ** 0.5
    speed = dist / max(0.001, (walk[-1][0] - walk[0][0]) / 1000)
worst = max(dev) if dev else 999
print("RESULT|R-62|%s|相手が歩く（平均 %.2f m/s）とき、見えている位置のずれ 最大 %.3f m（%d 点）" % ("PASS" if dev and worst <= 0.5 else "FAIL", speed, worst, len(dev)))
pick_h = re.search(r"PICK\|host\|bottle_exists=(\w+)", host); pick_j = re.search(r"PICK\|join\|has_bottle=(\w+)", join)
ok40 = pick_h and pick_j and pick_h.group(1) == "false" and pick_j.group(1) == "true"
print("RESULT|R-40b|%s|参加者が拾うと持ち物になり（%s）、ホストの画面からも消える（残っている=%s）" % ("PASS" if ok40 else "FAIL", pick_j and pick_j.group(1), pick_h and pick_h.group(1)))
