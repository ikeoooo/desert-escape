extends SceneTree
## N-03 用: 60 秒 (3600 フレーム) ランダムに動いて、エラー・警告が出ないか見る。ログの検索は run_grade.sh が行う。
## 使い方: godot_console --headless --path . --fixed-fps 60 --script test/autoplay.gd

const FRAMES := 3600
var rng := RandomNumberGenerator.new()
var frame := 0
var game: Node


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	rng.seed = 7
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = packed.instantiate()
	root.add_child(game)
	current_scene = game


func _process(_delta: float) -> bool:
	frame += 1
	if frame % 15 == 1:
		for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
			_key(k, rng.randf() < 0.5)
	if frame % 10 == 0:
		var ev := InputEventMouseMotion.new()
		ev.position = Vector2(640, 360)
		ev.relative = Vector2(rng.randf_range(-80.0, 80.0), rng.randf_range(-40.0, 40.0))
		Input.parse_input_event(ev)
	if frame % 7 == 0:
		_key(KEY_E, true)
	elif frame % 7 == 2:
		_key(KEY_E, false)
	if frame % 900 == 0:
		_key(KEY_R, true)
	elif frame % 900 == 3:
		_key(KEY_R, false)
	if frame >= FRAMES:
		print("AUTOPLAY|done|frames=%d collected=%d" % [frame, int(game.get("collected"))])
		quit(0)
	return false


func _key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)
