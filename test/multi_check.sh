#!/usr/bin/env bash
# 2 台の接続を確かめる（R-60、R-61、R-62、R-40 の全員の画面から消える）。同じ PC でホストと参加者を起動する。
# 使い方: bash test/multi_check.sh   結果は test/results/multi_*.log と multi_host.png / multi_join.png
set -u
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot_console}"
mkdir -p test/results
SHOTS="$(cd test/results && pwd -W 2>/dev/null || pwd)"
"$GODOT" --path . --audio-driver Dummy --resolution 640x360 --position 0,0 --script test/multi_bot.gd -- host "shots=$SHOTS" >test/results/multi_host.log 2>&1 &
H=$!
sleep 4
"$GODOT" --path . --audio-driver Dummy --resolution 640x360 --position 660,0 --script test/multi_bot.gd -- join "shots=$SHOTS" >test/results/multi_join.log 2>&1 &
J=$!
wait $H; wait $J
grep -h -E '^(MAP|PICK)\|' test/results/multi_host.log test/results/multi_join.log | tr -d '\r'
echo "エラー: host $(grep -c -E 'SCRIPT ERROR|ERROR:' test/results/multi_host.log) / join $(grep -c -E 'SCRIPT ERROR|ERROR:' test/results/multi_join.log)"
PYTHONUTF8=1 python test/multi_eval.py test/results/multi_host.log test/results/multi_join.log
