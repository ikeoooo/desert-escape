extends SceneTree
## 受入基準の自動採点の骨組み (requirements.md の ID ごとに関数を足す)。
## 実行: bash test/run_grade.sh     (ヘッドレス。--fixed-fps 60 なので 1 フレーム = 物理 1 ステップ)
## 画面を見る基準 (あり・なしの画素数など) は、ウィンドウ表示の別スクリプトにする (godot-run-observe の examples を参照)。
## 注意: シーンを作り直す採点では、作り直す前のノードの参照は解放済みになる。位置などは先に変数へ控える。

const W := 1280
const H := 720

var rows: Array = []


func _initialize() -> void:
	root.size = Vector2i(W, H)  # ヘッドレスは 64x64 になるので、実際の画面サイズに揃える
	_run()


func _run() -> void:
	t_n01()
	await t_n00()
	# ここに await t_r01() ... を足す
	for r in rows:
		print("RESULT|%s|%s|%s" % [r[0], r[1], r[2]])
	quit(0)


func rec(id: String, ok: bool, note: String) -> void:
	rows.append([id, "PASS" if ok else "FAIL", note])


func key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)


func fr(n: int) -> void:
	for i in n:
		await process_frame


## メインシーンを作り直して起動する (前のシーンは解放)
func start() -> void:
	if current_scene != null:
		var old := current_scene
		root.remove_child(old)
		old.free()
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var n := packed.instantiate()
	root.add_child(n)
	current_scene = n
	await fr(3)


func t_n01() -> void:
	var v := Engine.get_version_info()
	var ver := "%d.%d.%d" % [v["major"], v["minor"], v["patch"]]
	var w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	rec("N-01", ver == "4.7.2" and w == 1280 and h == 720, "version=%s size=%dx%d" % [ver, w, h])


## 例: メインシーンが起動して、ノードがある (これは採点の動作確認用。要件に合わせて置き換える)
func t_n00() -> void:
	await start()
	rec("N-00", current_scene != null, "メインシーンが起動する")
