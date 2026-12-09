# 無言で壊れる Godot の落とし穴

エラーが出ず、画面や挙動にだけ現れるもの。出典の多くは godogen（MIT）の手順書。自分で確認できたものには「実測」を付ける。

## 検証の仕方
- 実行時の `SCRIPT ERROR` は**その関数だけ止めて**ゲームは続行し、終了コードは0のまま（実測）。ログを検索して拾う。
- 型・構文は `--headless --check-only --script <file>` が確実（終了コード1）。ただし実行時にだけ出る誤りは拾えない（実測: 型チェック通過後に実行時エラーが出る例）。
- クラス名（`class_name`）を足したり変えたりしたら、先に `--headless --import`。

## 型付け
- 宣言とシグネチャすべてに型を付ける。`:=` は型が分からない右辺（`load(...).instantiate()`、`abs`/`clamp`/`min`/`max`、型なし配列・辞書の読み出し）で失敗する。型を明記するか、`absf` `clampf` `maxi` などの型付き版を使う。
- `rng.randf()` など Variant を返す所は、型を明示した変数で受ける。

## シーン生成（.tscn をコードで作る場合）
- 各ノードに `owner` を設定しないと保存で**消える**。ただし、読み込んだ GLB/.tscn の中身には入らない（巨大なファイルになる）。
- 保存前後でノード数を比べる（保存で黙って落ちる）。
- スクリプトを付けてから `@export` の値を設定する（順序が逆だと値が捨てられる）。
- ビルド用スクリプトの中のノードは、まだツリーの外。`look_at()` や `global_*` は効かない。

## 見た目・物理
- 手続きメッシュは `generate_normals()` が無いと影が出ない。
- 読み込んだメッシュに `create_trimesh_shape()` / `create_convex_shape()` を使うと 1fps 未満になる。Box/Sphere/Capsule を使う。
  - 実測: `create_convex_shape(true, true)` は 41 個の小さな板で約 950 ms（simplify が重い）。`(true, false)` は 2 ms。動的に作るなら simplify=false にし、壊す瞬間のフレーム間隔を採点で測る（item-hunt の N-05）。
- MultiMeshInstance3D と GLB の組み合わせは、保存でメッシュを失う。
- Raycast は `ConcavePolygonShape3D` に当たらないことがある。
- 減衰はフレーム率に依存させない: `speed *= exp(-rate * delta)`。

- `Vector2.angle_to()` は符号つき（-π〜π）。「向きのずれが範囲内か」は `absf(a.angle_to(b))` で比べる。符号を忘れると片側だけ通る（item-hunt R-11 で実測）。

## 撮影
- **`SceneTree` スクリプトの `_initialize()` の間は、ノードがまだツリーに入っていない。** `global_transform`、`look_at`、メッシュの境界を世界座標に直す処理がエラー（`is_inside_tree`）になる（実測）。3D の撮影シーンは**最初の `_process` で組み立てる**。この場合、動画の最初の1コマは空になる。
- `--write-movie` の最初のフレームは `_process` の前に描かれる。2D で位置を決めるだけなら初期化時に置いてよい。
- `SceneTree` スクリプトからは autoload を名前で呼べない。`root.get_node("Name")` を使う。
- 画像認識では、生成画像の左右・向き・数を誤ることが多い。**必ず目で見る**。
- **確かめ用のシーンにキャラを置くとき**（実測、train 2026-11-30）: ①ツリーに入れる前の `set_physics_process(false)` は `_ready` で戻る（`_physics_process` を持つスクリプト）。止めるなら入れたあとに `process_mode = PROCESS_MODE_DISABLED`。②床を置く（無いと重力で落ちて画面から消える）。③置いた向きをログに出し、画像と一緒に見る。スクリプトが向きを正面へ回したのに気づかず、前後逆の見た目を「正しい」と判定した。
- **前後・左右は画像で決めない。** 人型は `character-animation` の `anim.sh facing`、物は前の印で数値にする。

## 音（実測、train 2026-11-30）
- ヘッドレス（音の出先が無い）で音を鳴らすと、止めて消しても再生の後片付けがされず、終了時に「ObjectDB instances were leaked」「resources still in use」が出る（採点の「エラー・警告 0」が落ちる）。`DisplayServer.get_name() == "headless"` のときは鳴らさない。ループの音は `_exit_tree` で止める。

## 運用
- `screenshots/` には `.gdignore` を置く（インポート対象外）。`assets/` には置かない。
- 実行は `timeout` で包む（致命的エラーで止まったままになる環境がある。Windows では未発生）。

## シーンをスクリプトで作る (PackedScene.pack)
- `pack()` の前に、**自分で作ったノードにだけ `owner = ルート` を付ける**。GLB など `instantiate()` したものは、ルートだけに付け、子孫には付けない（付けると中身まで .tscn に保存される）。
- グループは `add_to_group(名前, true)`（persistent）でないと .tscn に残らない。
- サブシーンの中のノードは、外から `%名前` で引けない（owner が違う）。`$Hud/ItemsLabel` のようにパスで参照する。
- 再実行するとエディタでの手直しが消える。作る道具は「最初の一回用」と割り切る（item-hunt の `tools/build_scenes.gd`）。

## 焚火・パーティクル（results/13）
- 粒（`GPUParticles3D`）の `QuadMesh` は、画像が無いと**四角**に見える。`albedo_texture` に放射状の `GradientTexture2D`（中心が白、外が透明）を付けると丸くやわらかい。
- 粒の `StandardMaterial3D`: `billboard_mode = BILLBOARD_PARTICLES`、`vertex_color_use_as_albedo`、火の粉は加算（`BLEND_MODE_ADD`）、煙は通常の透明。色の変化は `ParticleProcessMaterial.color_ramp`（`GradientTexture1D`）、大きさの変化は `scale_curve`（`CurveTexture`）。
- 起動直後から粒が出ているように、`preprocess` に寿命と同じ秒数を入れる。`visibility_aabb` を粒の動く範囲より大きく（外れると消える）。
- 炎の揺れ: 部品の底を固定して伸び縮みさせるには、`position.y = p0.y + b − b × s`（b = メッシュの AABB の底の y、s = 縮尺）。
- 光（`OmniLight3D`）のゆらぎは、周波数の違う 2 つの sin を重ねると自然。値を変数に残すとテストで測れる（`light_energy_now`）。

## 炎のパーティクル（「1 枚に見える」を避ける。results/13 追記）
- **固定の形（メッシュ）の重なりは、1 枚の板に見える**。炎は `GPUParticles3D` の**立体の粒**にする。
- 粒の形: 低ポリの炎の舌（`CylinderMesh`、`top_radius = 0`、`radial_segments = 5`、`rings = 1`、`cap_top/bottom = false`）。`ParticleProcessMaterial.particle_flag_align_y = true` で、先が進む向き（上）を向く。材質は `UNSHADED`、`vertex_color_use_as_albedo`、`TRANSPARENCY_ALPHA`、`BLEND_MODE_ADD`、`CULL_DISABLED`。
- 動き: 根元の円盤から（`EMISSION_SHAPE_RING`、`emission_ring_axis = (0,1,0)`）、上向きの速度＋浮力（`gravity.y > 0`）、**`radial_accel` を負**にして中心へ寄せる（上ほど細くなる）、`turbulence_enabled` で揺れる、`scale_curve` で先が細くなって消える、`color_ramp` で黄→オレンジ→赤→透明。外側（大きく多い）と芯（小さく明るい）の 2 系統を重ねる。
- 色: **加算で重なると白く飛ぶ**。各色の alpha を 0.4〜0.6 に下げ、外側を濃いオレンジにする。
- 量のゆらぎは `amount_ratio` を毎フレーム更新（値を変数に残すとテストで測れる）。
- 消すとき: `emitting = false` だけでは**飛んでいる粒が残る**。`visible = false` を併用する。
- 検査（見本 `examples/firstperson-item-hunt/campfire_check.gd`）: 暖色の画素数の「あり・なし」に加え、**正面と真横から見た炎の外接枠の 幅÷高さ**（明るい暖色の画素の 3〜97 パーセンタイル。両方 0.25 以上で「1 枚の板でない」の代わりの指標）。
