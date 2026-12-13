#!/usr/bin/env bash
# 受入基準を自動採点する。結果は test/results/ に残る。
# 使い方: bash test/run_grade.sh   (プロジェクトのルートで。GODOT=godot_console のパスを環境変数で指定できる)
# 新しい要件を採点するときは、test/grade.gd に関数を足し、ID を test/expected_ids.txt に足す
# (ID が出ていないと FAIL にする = 採点が途中で止まっても、失敗に見える)。
set -u
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot_console}"
mkdir -p test/results

echo "== 取り込み (GLB・画像を読める状態にする) =="
"$GODOT" --headless --path . --import >/dev/null 2>&1

echo "== 採点 =="
"$GODOT" --headless --audio-driver Dummy --path . --fixed-fps 60 --script test/grade.gd >test/results/grade.log 2>&1
grep '^RESULT|' test/results/grade.log | tr -d '\r'
echo "採点中のエラー・警告の行数: $(grep -c -E 'SCRIPT ERROR|ERROR:|WARNING' test/results/grade.log)"
tr -d '\r' < test/expected_ids.txt | while read -r ID; do
  [ -z "$ID" ] && continue
  grep -q "^RESULT|$ID|" test/results/grade.log || echo "RESULT|$ID|FAIL|結果の行が出ていない (途中で止まった。grade.log を見る)"
done

# 分解表: ゲームに入れた GLB が検査を通った物か (通していない GLB があれば FAIL)
AUDIT_PY=.claude/skills/blender-item-pipeline/scripts/parts_audit.py
[ -f "$AUDIT_PY" ] && PYTHONUTF8=1 python "$AUDIT_PY" . | tee -a test/results/grade.log

echo "== 画面と音の採点 (ウィンドウが一瞬開く) =="
"$GODOT" --path . --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 --script test/grade_visual.gd >test/results/grade_visual.log 2>&1
grep '^RESULT|' test/results/grade_visual.log | tr -d '\r'
grep -q '^RESULT|R-13b|' test/results/grade_visual.log || echo "RESULT|R-13b|FAIL|結果の行が出ていない (grade_visual.log を見る)"
PYTHONUTF8=1 python test/loop_seam.py assets/audio/music_calm.ogg
