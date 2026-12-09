extends SceneTree
## 撮影ボット (item-hunt 用)。はじめに少し歩き、6 個のアイテムの手前へ順に移動して E で拾い、CLEAR を出す。
## 使い方: observe.sh <proj> --script test/presentation.gd --frames 480

const STEP_FRAMES := 55   # 1 個あたりのフレーム数
const WALK_FRAMES := 40   # 最初に W で歩くフレーム数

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
	if frame == 1:
		Input.action_press("move_forward")
	elif frame == WALK_FRAMES:
		Input.action_release("move_forward")
	if frame < WALK_FRAMES:
		return false
	var step := (frame - WALK_FRAMES) / STEP_FRAMES
	var phase := (frame - WALK_FRAMES) % STEP_FRAMES
	var pickups := get_nodes_in_group("pickup")
	if phase == 0 and pickups.size() > 0:
		# 次のアイテムの手前 (南側 0.7 m) に立って、そちらを向く
		var p := pickups[0] as Node3D
		var home: Vector3 = p.get("home_position")
		player.global_position = Vector3(home.x, 0.0, home.z + 0.7)
		player.rotation.y = 0.0
		var head := player.get_node("Head") as Node3D
		head.rotation.x = deg_to_rad(-25.0)
	elif phase == STEP_FRAMES / 2 and pickups.size() > 0:
		Input.action_press("interact")
	elif phase == STEP_FRAMES / 2 + 2:
		Input.action_release("interact")
	if step >= 6 + 1:
		return false
	return false
