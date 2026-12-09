extends SceneTree
## R-18 の画面の確認 (ウィンドウ表示で実行):
##  1) 暖色 (オレンジ) の画素を、火あり・火なしで数える
##  2) 炎が 1 枚の板でないこと: 正面と真横から見た炎 (明るい暖色) の外接枠の、幅 ÷ 高さ (どちらも 0.25 以上が基準)
## 使い方: godot_console --path . --script test/campfire_check.gd     出力: CAMP|with=…|without=…|front=幅x高さ|side=幅x高さ

var game: Node


func _initialize() -> void:
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = packed.instantiate()
	root.add_child(game)
	current_scene = game
	_run()


func warm_pixels() -> int:
	var img: Image = root.get_viewport().get_texture().get_image()
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.h >= 0.03 and c.h <= 0.12 and c.s > 0.55 and c.v > 0.6:
				n += 1
	return n


## 炎 (明るい暖色) の外接枠 (3〜97 パーセンタイル) の幅と高さ。火の位置の周りだけを見る
func flame_box(fire: Node3D) -> Vector2:
	var img: Image = root.get_viewport().get_texture().get_image()
	var cam := root.get_viewport().get_camera_3d()
	var c := cam.unproject_position(fire.global_position + Vector3(0.0, 0.4, 0.0))
	var xs: Array = []
	var ys: Array = []
	for y in range(maxi(0, int(c.y) - 220), mini(img.get_height(), int(c.y) + 140)):
		for x in range(maxi(0, int(c.x) - 200), mini(img.get_width(), int(c.x) + 200)):
			var col := img.get_pixel(x, y)
			if col.h >= 0.03 and col.h <= 0.17 and col.s > 0.35 and col.v > 0.85:
				xs.append(x)
				ys.append(y)
	if xs.size() < 20:
		return Vector2.ZERO
	xs.sort()
	ys.sort()
	var i0 := int(xs.size() * 0.03)
	var i1 := int(xs.size() * 0.97)
	return Vector2(float(xs[i1] - xs[i0]), float(ys[i1] - ys[i0]))


func look(player: Node3D, pos: Vector3, yaw_deg: float) -> void:
	player.global_position = pos
	player.rotation.y = deg_to_rad(yaw_deg)
	(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(-14.0)
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw


func _run() -> void:
	for i in 4:
		await process_frame
	var player := game.get_node("%Player") as Node3D
	var fire := get_nodes_in_group("campfire")[0] as Node3D
	var c := Vector3(fire.global_position.x, 0.0, fire.global_position.z)
	await look(player, c + Vector3(0.0, 0.0, 2.5), 0.0)      # 南から (正面)
	var front := flame_box(fire)
	var with_fire := warm_pixels()
	await look(player, c + Vector3(2.5, 0.0, 0.0), 90.0)     # 東から (真横)
	var side := flame_box(fire)
	await look(player, c + Vector3(0.0, 0.0, 2.5), 0.0)
	for f in get_nodes_in_group("campfire"):
		f.call("set_fire", false)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var without := warm_pixels()
	print("CAMP|with=%d|without=%d|front=%dx%d|side=%dx%d" % [with_fire, without, front.x, front.y, side.x, side.y])
	quit(0)
