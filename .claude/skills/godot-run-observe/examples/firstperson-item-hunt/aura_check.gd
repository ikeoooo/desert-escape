extends SceneTree
## R-17 の画面の確認: ポーションを見下ろす位置で、オーラありとなしの「紫の画素」を数える。ウィンドウ表示で実行する (ヘッドレスでは描かれない)。
## 使い方: godot_console --path . --script test/aura_check.gd     出力: AURA|with=…|without=…|ratio=…

var game: Node


func _initialize() -> void:
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	game = packed.instantiate()
	root.add_child(game)
	current_scene = game
	_run()


func purple_pixels() -> int:
	var img: Image = root.get_viewport().get_texture().get_image()
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.h >= 0.69 and c.h <= 0.86 and c.s > 0.28 and c.v > 0.35:
				n += 1
	return n


func _run() -> void:
	for i in 4:
		await process_frame
	var player := game.get_node("%Player") as Node3D
	player.global_position = Vector3(1.5, 0.0, 2.45)
	(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(-38.0)
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var with_aura := purple_pixels()
	for p in get_nodes_in_group("pickup"):
		p.call("set_aura", false)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var without := purple_pixels()
	print("AURA|with=%d|without=%d|ratio=%.1f" % [with_aura, without, float(with_aura) / maxf(float(without), 1.0)])
	quit(0)
