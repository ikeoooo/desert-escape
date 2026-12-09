#!/usr/bin/env bash
# observe.sh — Godot プロジェクトを「実行して画面を見る」ための一括実行
#
# 使い方:
#   observe.sh <プロジェクトdir> [オプション]
#
# オプション:
#   --out DIR         出力先 (既定: <proj>/screenshots/result)
#   --frames N        撮影するフレーム数 (既定 450 = 30fpsで15秒)
#   --fps N           撮影fps (既定 30)
#   --script FILE     撮影用 SceneTree スクリプト (省略時はメインシーンをそのまま実行)
#   --sheet N         コンタクトシートのコマ数 (既定 8)
#   --skip-check      型チェックを省く
#   --res WxH         画面の大きさ (例 640x360)。小さいほど、画像を読むトークンが減る
#   --evidence DIR    ゲート PASS のときだけ、証拠 (sheet/代表フレーム/要約) を DIR/<tag>/ に保存
#   --tag NAME        証拠の名前 (--evidence と併用。例: hud-score)
#
# 出力 (OUT 内): frame########.png / video.mp4 / sheet.png / import.log / check.log / run.log
# 終了コード: 0 = 全ゲート通過, 1 = どれか失敗 (最後の OBSERVE|... 行を読む)
#
# 注意: 撮影は --headless にしない。ヘッドレスは画面サイズが 64x64 になり、
#       画面サイズを実行時に取るゲームが壊れて見える。
set -u

PROJ_IN="${1:-}"
[ -n "$PROJ_IN" ] && shift
OUT=""; FRAMES=450; FPS=30; SCRIPT=""; SHEET=8; SKIP_CHECK=0; EVID=""; TAG=""; RES=""
while [ $# -gt 0 ]; do
  case "$1" in
    --evidence) EVID="$2"; shift 2 ;;
    --tag) TAG="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --frames) FRAMES="$2"; shift 2 ;;
    --fps) FPS="$2"; shift 2 ;;
    --script) SCRIPT="$2"; shift 2 ;;
    --sheet) SHEET="$2"; shift 2 ;;
    --skip-check) SKIP_CHECK=1; shift ;;
    --res) RES="$2"; shift 2 ;;   # 画面の大きさ (例 640x360)。小さいほど画像を読むトークンが減る
    *) echo "不明なオプション: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$PROJ_IN" ] || [ ! -f "$PROJ_IN/project.godot" ]; then
  echo "使い方: observe.sh <プロジェクトdir> [オプション]  (project.godot が必要)" >&2
  exit 2
fi
PROJ="$(cd "$PROJ_IN" && pwd)"

# --- godot を探す (Windows は出力が見える godot_console を優先) ---
GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
  # PATH に無いときは GODOT_DIR (godot_console がある場所) で補う
  for c in godot_console godot ${GODOT_DIR:+"$GODOT_DIR/godot_console"}; do
    if command -v "$c" >/dev/null 2>&1 || [ -x "$c" ] || [ -x "$c.exe" ]; then GODOT="$c"; break; fi
  done
fi
[ -z "$GODOT" ] && { echo "godot が見つかりません (環境変数 GODOT で指定可)" >&2; exit 2; }
command -v timeout >/dev/null 2>&1 && TO="timeout" || TO=""

winpath() { command -v cygpath >/dev/null 2>&1 && cygpath -m "$1" || echo "$1"; }

OUT="${OUT:-$PROJ/screenshots/result}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
cd "$PROJ" || exit 2

FAIL=0
echo "OBSERVE|start|proj=$PROJ out=$OUT godot=$GODOT"

# --- 1) 型・構文ゲート ---
CHECK_FAIL=0; CHECK_N=0
# 取り込み (新しい GLB・画像を読める状態にする)。--skip-check でも必ず行う
$TO${TO:+ 180} "$GODOT" --headless --import > "$OUT/import.log" 2>&1
if [ "$SKIP_CHECK" -eq 0 ]; then
  : > "$OUT/check.log"
  while IFS= read -r f; do
    CHECK_N=$((CHECK_N+1))
    res="$($TO${TO:+ 60} "$GODOT" --headless --check-only --script "$f" 2>&1)"; rc=$?
    if [ $rc -ne 0 ] || echo "$res" | grep -qE "SCRIPT ERROR|Parse Error"; then
      CHECK_FAIL=$((CHECK_FAIL+1))
      { echo "== $f (exit $rc)"; echo "$res" | grep -E "SCRIPT ERROR|Parse Error|ERROR" | head -5; } >> "$OUT/check.log"
    fi
  done < <(find . -name '*.gd' -not -path './.godot/*' -not -path './.claude/*' -not -path './addons/*' \
                -not -path './studio-tests/*' -not -path './docs/*' -not -path './screenshots/*' | sort)
  echo "OBSERVE|check|scripts=$CHECK_N failed=$CHECK_FAIL"
  [ "$CHECK_FAIL" -gt 0 ] && FAIL=1
fi

# --- 2) 撮影 (ウィンドウ表示・固定fps) ---
for f in "$OUT"/frame*.png "$OUT"/frame*.wav; do [ -e "$f" ] && rm -f "$f"; done
ARGS=(--write-movie "$(winpath "$OUT")/frame.png" --fixed-fps "$FPS" --quit-after "$FRAMES")
# --res: --write-movie は --resolution を無視するので、一時的に override.cfg で画面の大きさを変える (終わったら消す。既にあれば触らない)
OVR="$PROJ/override.cfg"; MADE_OVR=0
if [ -n "$RES" ] && [ ! -e "$OVR" ] && [[ "$RES" == *x* ]]; then
  printf '[display]
window/size/viewport_width=%s
window/size/viewport_height=%s
' "${RES%x*}" "${RES#*x}" > "$OVR"; MADE_OVR=1
fi
[ -n "$SCRIPT" ] && ARGS+=(--script "$(winpath "$(cd "$(dirname "$SCRIPT")" && pwd)/$(basename "$SCRIPT")")")
$TO${TO:+ 600} "$GODOT" "${ARGS[@]}" > "$OUT/run.log" 2>&1
RUN_RC=$?
[ "$MADE_OVR" = 1 ] && rm -f "$OVR"

# --- 3) ログゲート (実行時エラーは終了コード0のまま出るので grep で拾う) ---
LOG_ERR=$(grep -E "SCRIPT ERROR|Parse Error|^ERROR|WARNING" "$OUT/run.log" \
          | grep -viE "leaked|ObjectDB|RID alloc|resources still in use" | wc -l | tr -d ' ')
N_FRAMES=$(ls "$OUT"/frame*.png 2>/dev/null | wc -l | tr -d ' ')
echo "OBSERVE|run|exit=$RUN_RC frames=$N_FRAMES log_errors=$LOG_ERR"
[ "$LOG_ERR" -gt 0 ] && FAIL=1
[ "$N_FRAMES" -eq 0 ] && FAIL=1
[ "$LOG_ERR" -gt 0 ] && grep -E "SCRIPT ERROR|Parse Error|^ERROR|WARNING" "$OUT/run.log" | grep -viE "leaked|ObjectDB|RID alloc|resources still in use" | head -5 | sed 's/^/OBSERVE|logline|/'

# --- 4) 動画とコンタクトシート ---
if [ "$N_FRAMES" -gt 0 ] && command -v ffmpeg >/dev/null 2>&1; then
  ffmpeg -y -loglevel error -framerate "$FPS" -i "$OUT/frame%08d.png" \
         -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$OUT/video.mp4"
  STEP=$(( N_FRAMES / SHEET )); [ "$STEP" -lt 1 ] && STEP=1
  ROWS=$(( (SHEET + 3) / 4 ))
  ffmpeg -y -loglevel error -i "$OUT/frame%08d.png" \
         -vf "select='not(mod(n\,$STEP))',scale=640:-1,tile=4x$ROWS" -frames:v 1 -fps_mode vfr "$OUT/sheet.png"
  echo "OBSERVE|media|video=$OUT/video.mp4 sheet=$OUT/sheet.png"
else
  echo "OBSERVE|media|skipped (フレーム0枚、または ffmpeg なし)"
fi

# --- 5) 証拠の保存 (撮って捨てた画像は証拠にならない。ゲート PASS のときだけ残す) ---
if [ -n "$EVID" ]; then
  if [ -z "$TAG" ]; then echo "OBSERVE|evidence|--tag が必要です" >&2; FAIL=1
  elif [ "$FAIL" -ne 0 ]; then echo "OBSERVE|evidence|skipped (ゲート FAIL のため保存しない)"
  else
    case "$EVID" in /*|?:*) ED="$EVID/$TAG" ;; *) ED="$PROJ/$EVID/$TAG" ;; esac
    mkdir -p "$ED"
    cp "$OUT/sheet.png" "$ED/sheet.png"
    for pos in 25 50 75 100; do   # 代表フレーム (進行の 25/50/75/100%)
      n=$(( (N_FRAMES - 1) * pos / 100 ))
      cp "$(printf '%s/frame%08d.png' "$OUT" "$n")" "$ED/frame-$pos.png"
    done
    { echo "tag=$TAG"; echo "date=$(date '+%Y-%m-%d %H:%M')"; echo "frames=$N_FRAMES fps=$FPS"
      echo "gate=PASS check_scripts=$CHECK_N log_errors=$LOG_ERR"; echo "reviewed=未 (画像を目で見たら 'reviewed=はい 所見' に書き換える)"
    } > "$ED/summary.txt"
    echo "OBSERVE|evidence|saved=$ED"
  fi
fi

if [ "$FAIL" -eq 0 ]; then echo "OBSERVE|result|PASS (ゲート通過。次に sheet.png を目で見て判断する)"; else echo "OBSERVE|result|FAIL (check.log / run.log を確認)"; fi
exit "$FAIL"
