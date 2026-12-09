#!/usr/bin/env bash
# check_additions.sh <プロジェクトdir> — 追加の記録を点検する (読み取り専用)
# 環境変数 FREE_MIN (既定 10) / PER_CAT_MAX (既定: 自由枠の 3 割、最低 3)
# 出力: QUALITY|FAIL|内容 と QUALITY|summary|…  終了コード 0=PASS 1=FAIL 2=使い方
set -u
P="${1:-}"; [ -d "$P" ] || { echo "使い方: check_additions.sh <プロジェクトdir>" >&2; exit 2; }
T="$P/production/quality/additions.tsv"; CFG="$P/data/quality.cfg"
FREE_MIN="${FREE_MIN:-10}"; PER_CAT_MAX="${PER_CAT_MAX:-}"
F=0; std=" "; free=0; ids=" "; cats=""
fail() { echo "QUALITY|FAIL|$1"; F=$((F+1)); }
[ -f "$T" ] || { fail "記録がない: production/quality/additions.tsv"; echo "QUALITY|summary|fail=$F"; exit 1; }
[ -s "$P/production/quality/inventory.md" ] || fail "棚卸し (production/quality/inventory.md) がない"
while IFS=$'\t' read -r id waku cat what why key ev _ || [ -n "$id" ]; do
  case "$id" in ""|"#"*) continue ;; esac
  ev="${ev%$'\r'}"
  [ -n "$what" ] && [ -n "$why" ] && [ -n "$cat" ] || fail "$id: 分類・内容・理由のどれかが空"
  case "$ids" in *" $id "*) fail "$id: id が重複" ;; esac; ids="$ids$id "
  if [ -z "$ev" ] || [ ! -s "$P/$ev" ]; then fail "$id: 証拠のファイルがない (${ev:-空欄})"; fi
  case "$waku" in
    標準) std="$std$id " ;;
    自由) free=$((free+1)); cats="$cats$cat"$'\n'
          [ -n "$key" ] && [ "$key" != "-" ] || fail "$id: 自由枠は切り替えキーが必要" ;;
    *) fail "$id: 枠は 標準 か 自由 ($waku)" ;;
  esac
  if [ -n "$key" ] && [ "$key" != "-" ]; then
    grep -qE "^[[:space:]]*$key[[:space:]]*=" "$CFG" 2>/dev/null || fail "$id: data/quality.cfg にキー $key がない"
    grep -rqF --include='*.gd' -- "$key" "$P/scripts" 2>/dev/null || fail "$id: キー $key を scripts/ のどこも読んでいない"
  fi
done < "$T"
for s in S1 S2 S3 S4 S5; do case "$std" in *" $s "*) ;; *) fail "標準装備 $s がない" ;; esac; done
[ "$free" -ge "$FREE_MIN" ] || fail "自由枠が $free 個 (必要 $FREE_MIN)"
# 上限の指定がなければ自由枠の 3 割 (切り上げ、最低 3)
if [ -z "$PER_CAT_MAX" ]; then PER_CAT_MAX=$(( (free * 3 + 9) / 10 )); [ "$PER_CAT_MAX" -ge 3 ] || PER_CAT_MAX=3; fi
while read -r n c; do [ -n "${c:-}" ] && [ "$n" -gt "$PER_CAT_MAX" ] && fail "分類「$c」が $n 個 (上限 $PER_CAT_MAX)"; done < <(printf '%s' "$cats" | sort | uniq -c)
echo "QUALITY|summary|standard=$(echo $std | wc -w | tr -d ' ') free=$free fail=$F"
[ "$F" -eq 0 ]
