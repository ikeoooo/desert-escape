extends SceneTree
## 撮影ボット: 剣を拾い、正面の木箱を振って壊し、破片が飛び散って消えるところまで。
## 使い方: observe.sh <proj> --script test/presentation_sword.gd --frames 360 (30fps = 12 秒)

var game: Node
var player: Node3D
var frame := 0


func _initialize() -> void:
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = packed.instantiate()
	root.add_child(game)
	current_scene = game


func _process(_delta: float) -> bool:
	frame += 1
	if player == null:
		player = game.get_node_or_null("%Player") as Node3D
		return false
	var head := player.get_node("Head") as Node3D
	if frame == 5:   # 剣の手前に立つ (まだ拾わない)
		player.global_position = Vector3(0.4, 0.0, -2.4)
		head.rotation.x = deg_to_rad(-20.0)
	elif frame == 15:
		Input.action_press("interact")
	elif frame == 18:
		Input.action_release("interact")
	elif frame == 40:   # 木箱の 1.0 m 手前へ。正面を向く
		player.global_position = Vector3(0.0, 0.0, 0.5)
		head.rotation.x = deg_to_rad(-10.0)
	elif frame == 55:
		Input.action_press("attack")
	elif frame == 58:
		Input.action_release("attack")
	return false
