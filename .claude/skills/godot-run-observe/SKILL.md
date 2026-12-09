---
name: godot-run-observe
description: Godotプロジェクトを実際に起動して画面（連番画像・動画）を撮り、見える不具合を見つけて直す。画面や動きが変わる変更をしたあと、「完成」と報告する前、または「動作確認して」「画面を見て」と頼まれたときに使う。ビルドが通っただけでは完了にしない。
metadata:
  version: 0.2.9
  origin: godogen (MIT) の「実行して画面を見る」と Game Studios の「変更の種類ごとの証拠」を採用し、Windows 実測で補強
---

# Godot：実行して画面を見る

## 原則
1. **ビルドが通る ≠ 完成。** 動いている画面を見て判断する。
2. **実行時エラーは終了コード0のまま出る。** ログを検索して拾う（`scripts/observe.sh` が行う）。
3. **撮影はウィンドウ表示で行う。** `--headless` は画面サイズが 64x64 になり、画面サイズを実行時に取るゲームが壊れて見える。
4. **見ていないものは「確認済み」と書かない。**

## 手順
1. 実行する（このスキルのフォルダ内）:
   ```bash
   bash scripts/observe.sh <プロジェクトdir> --script templates/presentation.gd
   ```
   - 型・構文チェック → 撮影（固定fps）→ ログ検索 → `video.mp4` と `sheet.png` を作る。
   - 出力は `<proj>/screenshots/result/`。最後の `OBSERVE|result|` 行が PASS/FAIL。
   - 撮影ボットは `templates/presentation.gd` を**ゲームに合わせて書き換える**（キー、射撃、再開）。動きが最後まで進むこと。
2. **`sheet.png` を Read で開いて目で見る。** 次の点を確認する → 下の「見るもの」。
3. 見える不具合があれば直して、1に戻る。周回ごとに「何を見て、何を直したか」を1行で残す。
4. 完了条件: ゲートが PASS、`sheet.png` で確認済み、`video.mp4` の中身を確認済み。
5. 見た目・UIの変更は**証拠を残す**: `--evidence production/qa/evidence --tag <名前>`。保存後、画像を見て `summary.txt` の `reviewed=` を書き換える。変更の種類ごとに何が必要かは `references/evidence.md`。

## 見るもの（画面）
- 画面が真っ黒・真っ白・静止していないか（動きが進んでいるか）
- 主要な物（自機、敵、弾、HUD）が**見えて、大きさが妥当**か
- 物が画面外・重なり・描画順の誤りで隠れていないか
- 文字が切れる・重なる・読めない大きさでないか
- 状態の変化（スコア、HP、ゲームオーバー表示）が画面に反映されているか
- 時間経過で変わるはずのもの（難易度、数）が変わっているか

## 失敗したとき
- `FAIL` の理由は `check.log`（型・構文）と `run.log`（実行時）。
- 撮影が0枚: メインシーン未設定、起動時クラッシュ、`--script` のパス違いを疑う。
- 画面サイズ依存の挙動がおかしい: `--headless` を使っていないか確認。

## 詳しくは
- `references/evidence.md` … 変更の種類ごとの必要な証拠と保存のルール
- `references/windows-notes.md` … Windows 特有のつまずき（実測）
- `references/pitfalls.md` … 無言で壊れる Godot の落とし穴
- `references/effects-guide.md` … 演出の作り分け（**パーティクルで作るのが適当なときはパーティクル**。判断表）
- `references/acceptance-harness.md` … 受入基準を自動採点するテストの書き方（`examples/` に実例。3D 一人称は `examples/firstperson-item-hunt/`）
