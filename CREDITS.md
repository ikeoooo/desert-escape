# 素材の出典とライセンス

配信や公開リポジトリで使うため、素材は CC0 を優先する。CC0 で見つからなかった物だけ CC-BY を使い、ここに作者を表記する。
元のファイルは `assets_src/`（ゲームは読まない）、ゲームが読むのは `assets/`。

## 3D モデル（`assets/items/`、取得元: Poly Pizza）
| ゲームのファイル | 役 | 元の名前 / 作者 | ライセンス | 出典 |
|---|---|---|---|---|
| player.glb | 主人公（サラリーマンのおじさん） | Business Man / Quaternius | CC0 | https://poly.pizza/m/JFrLIKqvCH |
| old_man.glb | 煽りじじい | Grandpa / scaranto | CC0 | https://poly.pizza/m/mED3MPaQ6i |
| cactus.glb | サボテン | Cactus / Quaternius | CC0 | https://poly.pizza/m/HsEJgRLQWX |
| palm_tree.glb | オアシスのヤシの木 | Palm Tree / Quaternius | CC0 | https://poly.pizza/m/A6cKJYFsIb |
| bottle.glb | 水筒 | Water Bottle / Quaternius | CC0 | https://poly.pizza/m/KpxDpidn1Z |
| shoes.glb | 靴 | Boots / Isa Lousberg | CC0 | https://poly.pizza/m/7XCvej7wZU |
| base_hatch.glb | 地下基地の入口 | Trap Door / Quaternius | CC0 | https://poly.pizza/m/PALqVBff9b |
| parasol.glb | 日傘 | Parasol / Zsky | **CC-BY 3.0**（作者の表記が必要） | https://poly.pizza/m/FLEbO2jluO |

- player.glb は、要件（主人公 5,000 三角形以下）に合わせて Blender で三角形を減らした（6,714 → 4,654）。元は `assets_src/web/models/player.glb`。

## 音（`assets/audio/`、取得元: OpenGameArt、すべて CC0）
| ゲームのファイル | 役 | 元のファイル | 出典 |
|---|---|---|---|
| step_1.ogg, step_2.ogg | 砂の足音（1 歩ずつ切り出し） | sand_footsteps_0.mp3 | https://opengameart.org/content/water-splash-and-sand-footsteps |
| pickup.ogg | 拾う音 | splash1_0.wav | https://opengameart.org/content/water-splash-and-sand-footsteps |
| wind_loop.ogg | 風（ループにつなぎ直し） | Wind.ogg | https://opengameart.org/content/wind |
| rain_loop.ogg | 雨（ループにつなぎ直し） | 1.ogg | https://opengameart.org/content/rain-loopable |
| drink_loop.ogg, gulp.ogg, fill_bottle.ogg | 水を飲む・くむ | loop_water_01.ogg, bubble_02.ogg, splash_03.ogg | https://opengameart.org/content/40-cc0-water-splash-slime-sfx |
| click.ogg | ボタン | click.wav | https://opengameart.org/content/click |
| music_calm.ogg | アンビエントの曲（ループにつなぎ直し） | Relaxing_0.mp3 | https://opengameart.org/content/calm-loop |
| whistle.ogg | 口笛 | 自作（ffmpeg で合成。CC0 の口笛が見つからなかったため） | このリポジトリ |

## 画像（`assets/ui/`）
| ゲームのファイル | 役 | 作り方 |
|---|---|---|
| title.png | タイトル画面の背景 | Codex の画像生成（`assets_src/gen/title_art.png`） |
| parasol_overlay.png | 日傘を差したときの画面上部の覆い | Codex の画像生成（`assets_src/gen/parasol_overlay.png`、黒を透明に加工） |
