#!/usr/bin/env bash
# N-02: assets/items/ の GLB を別のものに差し替えても、ゲームのコードを変えずに起動できるか。
# 木箱を potion_red.glb に差し替えて起動し、エラーがなければ PASS。終わったら必ず元に戻す。
set -u
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot_console}"
A=assets/items
cp "$A/crate.glb" "$A/crate.glb.bak" || exit 1
cp "$A/potion_red.glb" "$A/crate.glb"
rm -f "$A/crate.glb.import"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . --quit-after 120 >test/results/swap.log 2>&1
CODE=$?
ERR=$(grep -c -E 'SCRIPT ERROR|ERROR:' test/results/swap.log)
mv -f "$A/crate.glb.bak" "$A/crate.glb"
rm -f "$A/crate.glb.import"
"$GODOT" --headless --path . --import >/dev/null 2>&1
if [ "$CODE" = 0 ] && [ "$ERR" = 0 ]; then
  echo "RESULT|N-02b|PASS|crate.glb を別 GLB に差し替えて起動 (終了コード0, エラー0)。元に戻した"
else
  echo "RESULT|N-02b|FAIL|終了コード=$CODE エラー=$ERR (test/results/swap.log)。元に戻した"
fi
