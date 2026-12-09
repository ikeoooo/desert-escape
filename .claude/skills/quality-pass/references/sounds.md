# 音の用意（①ウェブ → ②自作）

効果音・曲・環境音は**標準装備**。出来事ごとに先にウェブの素材を探し、合う物がない音だけを自作する。

## ① ウェブ
1. 要る音の表を作る（出来事・曲・環境音）。
2. すでに `assets_src/sounds_web/` にある物で足りるなら、それを使う。
3. OpenGameArt で **CC0** のページを探し、`python scripts/sound_fetch.py list <URL>` でライセンス・ファイル名・大きさを確かめる（取得しない）。
4. **取得の許可は 1 回にまとめて聞く**: ファイル名・取得元・大きさの表を出す。作業の最初に聞けば、後は止まらない。
5. 許可された物だけ `python scripts/sound_fetch.py get <プロジェクト> <URL> <ファイル名> <名前>`。
6. 使うファイルだけを `assets/sounds/` へ、役割の分かる名前でコピーする。出典は `production/qa/assets_web.md`（自動で記録）。

## 探し方の目安
| 要る音 | 検索の言葉 |
|---|---|
| ボタン・操作 | `opengameart CC0 interface sounds` / `UI click` |
| 命中・爆発・建設 | `opengameart CC0 impact sounds` / `explosion` |
| 曲 | `opengameart CC0 music loop <雰囲気>` |
| 環境音 | `opengameart CC0 <場所> ambience loop` |

- 使えるのは CC0 だけ（CC-BY などは道具が断る）。ほかのサイトを使いたいときは先に聞く。
- Kenney の公式サイトは自動の取得を拒む。回り込まない（OpenGameArt にある同じ物を使うか、ユーザーに取ってもらう）。

## ② 自作
次のときだけ、その音をコードや道具で作る: 合う CC0 がない / 取得が許可されない・返事がない / 取れない。
返事を待たずに進める作業では自作を仮に入れ、後で差し替えられる形（ゲームは `assets/sounds/` のファイルを読む）にする。

## 報告
音ごとに「ウェブ（出典）」か「自作（理由）」を表にする。聞こえ方と音量のつり合いは人が確認する。
