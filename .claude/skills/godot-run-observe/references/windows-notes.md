# Windows 特有のつまずき（実測）

| 症状 | 原因 | 対処 |
|---|---|---|
| コンソールに Godot のログが出ない | `godot.exe` は GUI 版 | `godot_console.exe` を使う（`godot.exe` と同じフォルダに置く） |
| ゲームが壊れて見える（右・下に湧かない、画面端で止まる） | `--headless` では画面が 64x64。`get_viewport_rect().size` を使う実装が影響を受ける | 撮影・採点は**ウィンドウ表示**で実行。定数で画面サイズを持つゲームは影響なし |
| `/xxx` が `C:/Program Files/Git/xxx` に化ける | Git Bash が `/` 始まりの引数をパスと誤認して変換 | `MSYS_NO_PATHCONV=1`、またはシェルで実在するパスだけ変換 |
| Python が文字化け・読み込み失敗で黙ってスキップ | 既定の文字コードが cp932 | `PYTHONUTF8=1` |
| Git Bash の `python3` が動かない | Microsoft Store のダミー | 実体の Python を指す代替コマンドを PATH の先頭に置く |
| `rsync` がない | Windows に無い | コピー用途なら `cp -a` で代替 |
| 撮影中にウィンドウが一瞬開く | 実ウィンドウで描画するため | 仕様。撮影中は他の作業を避ける |
| 同じ PATH でも新しい設定が見えない | 既存シェルは古い PATH のまま | 新しいシェルを開く |

## 速度の目安
- 240フレーム撮影＋ゲート: 約15〜20秒
- 受入テスト（60秒相当を数本）: 約2分（ウィンドウ表示、`--fixed-fps 60`）

## このPCの前提
- Godot 4.7.2（標準版）: `C:\Users\lovei\godot-lab\tools\godot.exe`, `godot_console.exe`（PATH 登録済み）。
  PATH に無いシェルでは、環境変数 `GODOT_DIR=/c/Users/lovei/godot-lab/tools`（または `GODOT=<実行ファイル>`）で補う
- ffmpeg（winget 版）、Git Bash
- ImageMagick は未導入。コンタクトシートは ffmpeg の `tile` フィルタで作る
