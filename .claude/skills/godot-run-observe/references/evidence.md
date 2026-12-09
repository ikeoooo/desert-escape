# 変更の種類ごとの「必要な証拠」

出典: Game Studios の規約（変更の種類 → 証拠）を、このスキルの道具に対応づけた。

| 変更の種類 | 必要な証拠 | 保存先（例） | 道具 | 未達のときの扱い |
|---|---|---|---|---|
| ロジック（数式・AI・状態遷移） | 自動テストが通る | `tests/unit/` | `acceptance-harness.md` | **ブロック**（完了にしない） |
| 統合（複数の仕組みにまたがる） | 統合テスト、または記録したプレイ | `tests/integration/` | 受入ハーネス＋撮影 | ブロック |
| 見た目・操作感・動き | **保存した画像**＋確認者の所見 | `production/qa/evidence/<tag>/` | `observe.sh --evidence ... --tag ...` | ブロック |
| UI（HUD・メニュー・画面） | **触れた画面ごと**の保存画像 | 同上 | 画面ごとに撮影スクリプトで状態を作る | ブロック |
| 数値の調整（バランス） | スモークチェック（ゲート PASS） | `production/qa/` | `observe.sh` | 助言（警告のみ） |

## 運用ルール
1. **撮って捨てた画像は証拠にならない。** 閉じる時点でファイルとして残っていること。
2. **証拠はゲート PASS のときだけ保存する**（`observe.sh` がそうする）。失敗した状態を証拠にしない。
3. **保存 ≠ 確認。** `summary.txt` の `reviewed=未` を、画像を見て `reviewed=はい 所見` に直して初めて完了。
4. UI は、状態ごとに撮る（通常、ゲームオーバー、エラー表示など）。1枚で済ませない。
5. 見た目の証拠に**敵・弾など主要物が写っているか**を確認する（今回の試験で、写っていない証拠画像があった）。

## 使い方
```bash
bash scripts/observe.sh <proj> --script templates/presentation.gd \
     --evidence production/qa/evidence --tag hud-score
```
`production/qa/evidence/hud-score/` に `sheet.png`、`frame-25/50/75/100.png`、`summary.txt` が残る。
