#!/usr/bin/env bash
# 受入基準を自動採点する。結果は test/results/ に残る。
# 使い方: bash test/run_grade.sh   (プロジェクトのルートで)
set -u
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot_console}"
mkdir -p test/results

echo "== 取り込み (GLB を読める状態にする) =="
"$GODOT" --headless --path . --import >/dev/null 2>&1

echo "== 採点 (R-01〜R-18, N-01, N-02, N-04) =="
"$GODOT" --headless --path . --fixed-fps 60 --script test/grade.gd >test/results/grade.log 2>&1
grep '^RESULT|' test/results/grade.log | tr -d '\r'
GRADE_ERR=$(grep -c -E 'SCRIPT ERROR|ERROR:|WARNING' test/results/grade.log)
echo "採点中のエラー・警告の行数: $GRADE_ERR"
for ID in N-01 N-02 N-04 R-01 R-02 R-03 R-04 R-05 R-06 R-07 R-08 R-09 R-10 R-11 R-12 R-13 R-14 R-15 R-16 N-05 R-17 R-18; do
  grep -q "^RESULT|$ID|" test/results/grade.log || echo "RESULT|$ID|FAIL|結果の行が出ていない (途中で止まった。grade.log を見る)"
done

echo "== R-17 オーラの画面 (ウィンドウ表示で、紫の画素を数える。数秒ウィンドウが開く) =="
"$GODOT" --path . --script test/aura_check.gd >test/results/aura.log 2>&1
AL=$(grep -a '^AURA|' test/results/aura.log | tr -d '\r' | head -1)
AW=$(echo "$AL" | sed -n 's/.*with=\([0-9]*\).*/\1/p'); AO=$(echo "$AL" | sed -n 's/.*without=\([0-9]*\).*/\1/p')
if [ -n "$AW" ] && [ "$AW" -ge 300 ] && [ "$AW" -ge $(( (${AO:-0} + 1) * 3 )) ]; then
  echo "RESULT|R-17b|PASS|紫の画素 オーラあり=$AW なし=$AO (基準: 300 以上、かつなしの 3 倍以上)"
else
  echo "RESULT|R-17b|FAIL|紫の画素 オーラあり=${AW:-?} なし=${AO:-?} (test/results/aura.log)"
fi

echo "== R-18 焚火の画面 (ウィンドウ表示で、暖色の画素を数える。数秒ウィンドウが開く) =="
"$GODOT" --path . --script test/campfire_check.gd >test/results/campfire.log 2>&1
CL=$(grep -a '^CAMP|' test/results/campfire.log | tr -d '\r' | head -1)
CW=$(echo "$CL" | sed -n 's/.*with=\([0-9]*\).*/\1/p'); CO=$(echo "$CL" | sed -n 's/.*without=\([0-9]*\).*/\1/p')
if [ -n "$CW" ] && [ "$CW" -ge 500 ] && [ "$CW" -ge $(( (${CO:-0} + 1) * 5 )) ]; then
  echo "RESULT|R-18b|PASS|暖色の画素 火あり=$CW 火なし=$CO (基準: 500 以上、かつ火なしの 5 倍以上)"
else
  echo "RESULT|R-18b|FAIL|暖色の画素 火あり=${CW:-?} 火なし=${CO:-?} (test/results/campfire.log)"
fi
FB=$(echo "$CL" | sed -n 's/.*front=\([0-9]*\)x\([0-9]*\).*/\1 \2/p'); SB=$(echo "$CL" | sed -n 's/.*side=\([0-9]*\)x\([0-9]*\).*/\1 \2/p')
FW=${FB% *}; FH=${FB#* }; SW=${SB% *}; SH=${SB#* }
if [ -n "$FW" ] && [ -n "$SW" ] && [ "${FH:-0}" -gt 0 ] && [ "${SH:-0}" -gt 0 ] && [ $(( FW * 100 / FH )) -ge 25 ] && [ $(( SW * 100 / SH )) -ge 25 ]; then
  echo "RESULT|R-18c|PASS|炎の幅÷高さ 正面=$(( FW * 100 / FH ))% 真横=$(( SW * 100 / SH ))% (基準: どちらも 25% 以上 = 1 枚の板でない。正面 ${FW}x${FH}px、真横 ${SW}x${SH}px)"
else
  echo "RESULT|R-18c|FAIL|炎の幅÷高さ 正面=${FW:-?}x${FH:-?} 真横=${SW:-?}x${SH:-?} (test/results/campfire.log)"
fi

echo "== N-03 自動プレイ 60 秒 =="
"$GODOT" --headless --path . --fixed-fps 60 --script test/autoplay.gd >test/results/autoplay.log 2>&1
grep '^AUTOPLAY|' test/results/autoplay.log | tr -d '\r'
ERR=$(grep -c 'SCRIPT ERROR' test/results/autoplay.log)
WARN=$(grep -c 'WARNING' test/results/autoplay.log)
if [ "$ERR" = 0 ] && [ "$WARN" = 0 ] && grep -q '^AUTOPLAY|done' test/results/autoplay.log; then
  echo "RESULT|N-03|PASS|60秒 (3600フレーム) で SCRIPT ERROR=$ERR WARNING=$WARN"
else
  echo "RESULT|N-03|FAIL|SCRIPT ERROR=$ERR WARNING=$WARN (test/results/autoplay.log)"
fi

echo "== N-02 差し替え試験 (GLB を入れ替えても、コード変更なしで動く) =="
bash test/swap_check.sh
