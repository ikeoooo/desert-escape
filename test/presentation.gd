extends SceneTree
## 撮影ボット（godot-run-observe 用）。1 人で開始し、場面を順に切り替えて歩く。
## 使い方: bash .claude/skills/godot-run-observe/scripts/observe.sh . --script test/presentation.gd --frames 450
## 場面: 0 スタートと煽りじじい → 90 オアシス → 150 昼の砂丘 → 210 雨 → 270 日傘 → 330 夕方 → 390 夜

var frame := 0
var game: Node


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)  # テスト中は音を出さない
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var main: Node = packed.instantiate()
	root.add_child(main)
	current_scene = main
	game = main.get_node("Game")
	root.get_node("Net").start_solo.call_deferred("いけお")


func _key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)


func _face(p: Node3D, target: Vector3) -> void:
	var to := target - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)


func _put(p: Node3D, x: float, z: float) -> void:
	p.position = Vector3(x, game.terrain.height_at(x, z), z)


func _process(_delta: float) -> bool:
	frame += 1
	var p: Node3D = game.local_player
	if p == null:
		return false
	match frame:
		5:
			game.day.set_hour(8.5)
			_face(p, game.old_man.global_position)
			game.old_man.taunt(0)
		40:
			_key(KEY_W, true)
		90:
			var oasis: Node3D = game.get_node("Spawners/Oases").get_child(0)
			_put(p, oasis.global_position.x + 26.0, oasis.global_position.z + 8.0)
			_face(p, oasis.global_position)
			game.day.set_hour(10.5)
		150:
			_put(p, 300.0, -200.0)
			p.rotation.y = 0.6
			game.day.set_hour(13.0)
		210:
			game.rain.set_raining(true)
		270:
			game.rain.set_raining(false)
			p.grant("parasol")
			p.parasol_open = true
			game.day.set_hour(15.5)
		330:
			p.parasol_open = false
			game.day.set_hour(18.1)
			p.rotation.y = -PI / 2.0  # 西を向く
		390:
			game.day.set_hour(23.0)
	if frame > 40 and frame % 60 == 20:
		p.rotate_y(0.25)
	return false
