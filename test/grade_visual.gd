extends SceneTree
## 画面で見る採点（ウィンドウ表示で実行。bash test/run_grade.sh の最後に自動で回る）。
## R-13b: 12 時と 0 時の画面の平均輝度の比が 3 倍以上。

var _shots := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)  # テスト中は音を出さない
	call_deferred("_go")


func _go() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var n := packed.instantiate()
	root.add_child(n)
	current_scene = n
	await process_frame
	root.get_node("Net").start_solo("テスト")
	for i in 120:
		await process_frame
	var g: Node = n.get_node("Game")
	g.hud.visible = false
	g.day.running = false
	var lum := {}
	for h in [12.0, 0.0]:
		g.day.set_hour(h)
		for i in 30:
			await process_frame
		var img := root.get_texture().get_image()
		img.resize(160, 90)
		var s := 0.0
		for y in 90:
			for x in 160:
				var c := img.get_pixel(x, y)
				s += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
		lum[h] = s / (160.0 * 90.0)
	var ratio: float = lum[12.0] / maxf(lum[0.0], 0.0001)
	print("RESULT|R-13b|%s|12 時の平均輝度 %.3f、0 時 %.3f、比 %.1f 倍" % ["PASS" if ratio >= 3.0 else "FAIL", lum[12.0], lum[0.0], ratio])
	quit(0)
