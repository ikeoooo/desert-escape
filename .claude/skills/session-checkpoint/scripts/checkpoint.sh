#!/usr/bin/env bash
# checkpoint.sh — 作業の記録場所 (production/session-state/active.md) の作成・表示・検査
#
# 使い方:
#   checkpoint.sh init  [プロジェクトdir]   雛形から作る (既にあれば何もしない)
#   checkpoint.sh show  [プロジェクトdir]   チェックポイントを表示 (再開時に最初に読む)
#   checkpoint.sh check [プロジェクトdir]   書式を検査 (印・長さ・未記入)
#   checkpoint.sh log   [プロジェクトdir] <種別> <内容...>   出来事を 1 行、production/test-log.md に追記 (種別: 決定・結果・失敗・学び・確認待ち)
#
# 規約 (Game Studios の active.md と互換):
#   - 場所: <proj>/production/session-state/active.md   (gitignore 推奨)
#   - <!-- CHECKPOINT --> と <!-- /CHECKPOINT --> の間が「再開に必要な状態」。上書きし、追記しない
#   - 25行・3000文字まで。それ以降の「経過」は自由記述
# 終了コード: 0=問題なし(WARN可) / 1=FAIL
set -u
CMD="${1:-}"; PROJ="${2:-.}"
HERE="$(cd "$(dirname "$0")" && pwd)"
TPL="$HERE/../templates/active.md"
STATE="$PROJ/production/session-state/active.md"
TESTLOG="$PROJ/production/test-log.md"
MAX_LINES=25; MAX_CHARS=3000
OPEN_RE='^[[:space:]]*<!-- CHECKPOINT -->[[:space:]]*$'
CLOSE_RE='^[[:space:]]*<!-- /CHECKPOINT -->[[:space:]]*$'

say() { echo "CHECKPOINT|$1|$2"; }
extract() { tr -d '\r' < "$STATE" | awk -v o="$OPEN_RE" -v c="$CLOSE_RE" '$0 ~ c {f=0} f {print} $0 ~ o {f=1}'; }

do_check() {
  local fail=0
  if [ ! -f "$STATE" ]; then say FAIL "記録がありません: $STATE (init で作る)"; return 1; fi
  local no nc lo lc
  no=$(tr -d '\r' < "$STATE" | grep -c "$OPEN_RE"); nc=$(tr -d '\r' < "$STATE" | grep -c "$CLOSE_RE")
  if [ "$no" -ne 1 ] || [ "$nc" -ne 1 ]; then
    say FAIL "印の数が不正 (開き=$no 閉じ=$nc)。どちらも1つずつ必要。閉じ印が無いと、経過まで『再開に必要な状態』として読まれる"; return 1
  fi
  lo=$(tr -d '\r' < "$STATE" | grep -n "$OPEN_RE" | cut -d: -f1); lc=$(tr -d '\r' < "$STATE" | grep -n "$CLOSE_RE" | cut -d: -f1)
  [ "$lo" -ge "$lc" ] && { say FAIL "印の順序が逆 (開き=$lo行 閉じ=$lc行)"; return 1; }
  local body lines chars
  body="$(extract)"; lines=$(printf '%s\n' "$body" | wc -l | tr -d ' '); chars=$(printf '%s' "$body" | wc -m | tr -d ' ')
  [ "$lines" -gt "$MAX_LINES" ] && { say FAIL "チェックポイントが長い: ${lines}行 (上限 $MAX_LINES)。詳細は『経過』へ"; fail=1; }
  [ "$chars" -gt "$MAX_CHARS" ] && { say FAIL "チェックポイントが長い: ${chars}文字 (上限 $MAX_CHARS)"; fail=1; }
  # 未記入 = 項目の値が [2文字以上] のまま。チェックボックス [ ] [x] は1文字なので数えない
  local ph; ph=$(printf '%s\n' "$body" | grep -cE '\*\*[^*]+:\*\* *\[[^]]{2,}\]') || true
  [ "${ph:-0}" -gt 0 ] && say WARN "未記入の項目が ${ph} 個ある ([...] のまま)"
  [ "$fail" -eq 0 ] && say OK "書式は正常 (${lines}行 ${chars}文字)"
  return "$fail"
}

case "$CMD" in
  init)
    if [ -f "$STATE" ]; then say OK "既にあります: $STATE"; exit 0; fi
    mkdir -p "$(dirname "$STATE")"; cp "$TPL" "$STATE"
    say OK "作成: $STATE"
    say HINT "production/session-state/ は .gitignore に入れる (ブランチを替えても残るため、別ブランチの記録を誤読しない)"
    ;;
  check) do_check; exit $? ;;
  show)
    do_check >/dev/null 2>&1; rc=$?
    if [ ! -f "$STATE" ]; then say FAIL "記録がありません: $STATE"; exit 1; fi
    if [ "$rc" -ne 0 ]; then do_check; echo "(書式不正のため表示しません。直してから読む)"; exit 1; fi
    echo "=== 作業の記録 (最終更新 $(date -r "$STATE" '+%Y-%m-%d %H:%M' 2>/dev/null || echo '不明')) ==="
    extract
    cur="$(git -C "$PROJ" branch --show-current 2>/dev/null || true)"
    rec="$(extract | sed -n -E 's/^\*\*(Branch|ブランチ)(:\*\*|\*\*:)[[:space:]]*//p' | head -1 | tr -d '`\r' | sed -E 's/[[:space:]].*//')"
    case "$rec" in ''|'['*) ;; *) [ -n "$cur" ] && [ "$cur" != "$rec" ] && echo "[!] この記録は '$rec' ブランチのもの。いまは '$cur'。まだ有効か確認してから従う" ;; esac
    echo "(詳細は $STATE の『経過』)"
    if [ -f "$TESTLOG" ]; then echo "=== テストの記録 (末尾 8 行。全部は $TESTLOG) ==="; tail -8 "$TESTLOG" | tr -d '\r'; fi
    ;;
  log)
    KIND="${3:-}"; shift 3 2>/dev/null || true; MSG="$*"
    [ -n "$KIND" ] && [ -n "$MSG" ] || { echo "使い方: checkpoint.sh log [プロジェクトdir] <種別> <内容...>" >&2; exit 2; }
    case "$KIND" in 決定|結果|失敗|学び|確認待ち) ;; *) say WARN "種別は 決定・結果・失敗・学び・確認待ち のどれか (今回: $KIND)" ;; esac
    mkdir -p "$(dirname "$TESTLOG")"
    [ -f "$TESTLOG" ] || printf '# テストの記録\n\n## 記録\n' > "$TESTLOG"
    printf -- '- %s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M')" "$KIND" "$MSG" >> "$TESTLOG"
    say OK "追記: $TESTLOG"
    ;;
  *) echo "使い方: checkpoint.sh init|show|check|log [プロジェクトdir]" >&2; exit 2 ;;
esac
