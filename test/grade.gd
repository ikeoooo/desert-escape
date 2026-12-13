extends SceneTree
## 受入基準の自動採点（requirements.md の ID ごと）。
## 実行: bash test/run_grade.sh     (ヘッドレス。--fixed-fps 60 なので 1 フレーム = 物理 1 ステップ)
## 画面の明るさ（R-13）は test/grade_visual.gd（ウィンドウ表示）。2 台の接続（R-60、R-62）は test/multi_check.sh。
## 注意: シーンを作り直す採点では、作り直す前のノードの参照は解放済みになる。位置などは先に変数へ控える。

const W := 1280
const H := 720

var rows: Array = []
const PLAYING := 0
const DEAD := 1
const ESCAPED := 2


func _initialize() -> void:
	root.size = Vector2i(W, H)  # ヘッドレスは 64x64 になるので、実際の画面サイズに揃える
	_run()


func _run() -> void:
	t_n01()
	t_n02()
	await t_r01_r02_r03()
	await t_r10()
	await t_r11()
	t_r12()
	await t_r13_dir()
	t_r14()
	await t_r20()
	await t_r21()
	await t_r22()
	await t_r30()
	await t_r31()
	await t_r32()
	await t_r40_r41()
	await t_r42()
	await t_r43()
	await t_r50()
	await t_r51()
	await t_r52_r53()
	await t_r54()
	await t_r61()
	await t_r64()
	await t_r80()
	await t_r82()
	t_r83()
	for r in rows:
		print("RESULT|%s|%s|%s" % [r[0], r[1], r[2]])
	quit(0)


func rec(id: String, ok: bool, note: String) -> void:
	rows.append([id, "PASS" if ok else "FAIL", note])


func key(k: int, down: bool) -> void:
	var ev = InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)


func fr(n: int) -> void:
	for i in n:
		await process_frame


func game() -> Node:
	return current_scene.get_node("Game")


func pl() -> Node:
	return game().local_player


## メインシーンを作り直し、1 人で開始する（前のシーンは解放）
func start() -> void:
	if current_scene != null:
		var old = current_scene
		root.remove_child(old)
		old.free()
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var n = packed.instantiate()
	root.add_child(n)
	current_scene = n
	await fr(2)
	root.get_node("Net").start_solo("テスト")
	for i in 60:
		await fr(1)
		if game().local_player != null:
			break
	await fr(2)
	game().rain.reset(false)
	game().day.set_hour(12.0)


## プレイヤーを (x, z) に置く
func put(x: float, z: float) -> void:
	var p = pl()
	p.position = Vector3(x, game().terrain.height_at(x, z), z)


func first_of(spawner: String) -> Node3D:
	var s = game().get_node("Spawners/" + spawner)
	return s.get_child(0) as Node3D if s.get_child_count() > 0 else null


func t_n01() -> void:
	var v = Engine.get_version_info()
	var ver = "%d.%d.%d" % [v["major"], v["minor"], v["patch"]]
	var w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var cs = _find_files("res://", ".cs")
	rec("N-01", ver == "4.7.2" and w == 1280 and h == 720 and cs.is_empty(), "version=%s size=%dx%d cs=%d" % [ver, w, h, cs.size()])


func t_n02() -> void:
	var bad = []
	for ext in [".gd", ".tscn", ".tres"]:
		for f in _find_files("res://", ext):
			if f.begins_with("res://test/"):
				continue
			if FileAccess.get_file_as_string(f).contains("assets_src"):
				bad.append(f)
	var glb_ok = true
	for f in _find_files("res://", ".tscn"):
		var t = FileAccess.get_file_as_string(f)
		for line in t.split("\n"):
			if line.contains(".glb") and not line.contains("res://assets/items/"):
				glb_ok = false
	rec("N-02", bad.is_empty() and glb_ok, "assets_src を読む所=%s GLB は assets/items だけ=%s" % [bad, glb_ok])


func _find_files(dir: String, ext: String) -> Array:
	var out = []
	var d = DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if sub.begins_with(".") or sub == "assets_src" or sub == "addons":
			continue
		out.append_array(_find_files(dir.path_join(sub), ext))
	return out


func t_r01_r02_r03() -> void:
	await start()
	var p = pl()
	p.rotation.y = 0.0
	var a = p.position
	var cam_min = INF
	var cam_max = -INF
	var steps0 = p.step_count
	key(KEY_W, true)
	for i in 60:
		await fr(1)
		if i > 10:
			cam_min = minf(cam_min, p.camera.position.y)
			cam_max = maxf(cam_max, p.camera.position.y)
	key(KEY_W, false)
	var b = p.position
	var d = Vector2(b.x - a.x, b.z - a.z).length()
	var forward = b.z < a.z
	rec("R-01", absf(d - 4.0) <= 0.2 and forward, "1 秒で %.2f m 前へ=%s" % [d, forward])
	var steps_walk = p.step_count - steps0
	await fr(30)
	var after = absf(p.camera.position.y)
	var swing = cam_max - cam_min
	rec("R-02", swing >= 0.02 and swing <= 0.06 and after <= 0.005, "振れ幅 %.3f m、止まって 0.5 秒後 %.4f m" % [swing, after])
	var s1 = p.step_count
	await fr(60)
	var steps_still = p.step_count - s1
	rec("R-03", steps_walk >= 1 and steps_walk <= 3 and steps_still == 0 and p.footsteps.stream != null, "歩いて 1 秒で %d 歩（1 歩 1 回鳴らす）、止まって 1 秒で %d 回" % [steps_walk, steps_still])


func t_r10() -> void:
	var g = game()
	var hr = g.terrain.height_range(1990.0)
	var compass = current_scene.find_children("*Compass*", "", true, false).size() + current_scene.find_children("*Map*", "Control", true, false).size()
	rec("R-10", hr.y - hr.x >= 5.0 and g.terrain.radius == 2000.0 and compass == 0, "高さの差 %.1f m、半径 %.0f m、地図・コンパス %d 個" % [hr.y - hr.x, g.terrain.radius, compass])


func t_r11() -> void:
	var g = game()
	g.day.set_hour(8.0)
	await fr(3600)
	var dh = g.day.hour - 8.0
	rec("R-11", absf(dh - 1.0) <= 0.05, "実時間 60 秒で %.3f 時間" % dh)


func t_r12() -> void:
	var t12 = temp_at(12.0)
	var t0 = temp_at(0.0)
	rec("R-12", absf(t12 - 40.0) <= 2.0 and absf(t0 - 5.0) <= 2.0, "12 時 %.1f℃、0 時 %.1f℃" % [t12, t0])


func t_r13_dir() -> void:
	var sun = game().day.sun
	game().day.set_hour(7.0)
	var morning = sun.direction_to_sun
	game().day.set_hour(17.0)
	var evening = sun.direction_to_sun
	game().day.set_hour(12.0)
	var noon = sun.direction_to_sun
	rec("R-13a", morning.x > 0.5 and evening.x < -0.5 and noon.y > 0.8 and morning.y > 0.0, "朝の太陽 %s（東 = +X）、夕方 %s（西）、昼 %s（明るさの比は R-13b: grade_visual）" % [morning.snappedf(0.01), evening.snappedf(0.01), noon.snappedf(0.01)])


func t_r14() -> void:
	var found = []
	for f in _find_files("res://scripts", ".gd"):
		var t = FileAccess.get_file_as_string(f)
		for w in ["sleep", "fatigue", "stamina", "睡眠", "疲れ"]:
			if t.contains(w):
				found.append(f)
	rec("R-14", found.is_empty(), "睡眠・疲れの数値と操作 %s" % [found])


func _water_rate(hour: float) -> float:
	var g = game()
	g.day.running = false
	g.day.set_hour(hour)
	var p = pl()
	p.water.water = 80.0
	var w0 = p.water.water
	await fr(600)
	g.day.running = true
	return (p.water.water - w0) / 10.0


func t_r20() -> void:
	await start()
	var day = await _water_rate(12.0)
	var night = await _water_rate(0.0)
	var start_ok = absf(cfg().num("water.start") - 100.0) < 0.01 and absf(cfg().num("water.max") - 100.0) < 0.01
	rec("R-20", absf(-day - 0.12) <= 0.01 and absf(-night - 0.06) <= 0.01 and start_ok, "昼 %.3f/秒、夜 %.3f/秒 減る（最大・開始 100=%s）" % [-day, -night, start_ok])


func t_r21() -> void:
	var p = pl()
	p.water.water = 0.0
	p.water.health = cfg().num("water.health_max")
	game().day.running = false
	var died_at = -1.0
	for i in 7200:
		await fr(1)
		p.water.water = 0.0
		if p.state == DEAD and died_at < 0.0:
			died_at = (i + 1) / 60.0
			break
	game().day.running = true
	rec("R-21", absf(died_at - 100.0) <= 10.0, "水分 0 が %.1f 秒続いて死亡" % died_at)


func t_r22() -> void:
	await start()
	await fr(5)
	var hud = game().hud
	var ok = true
	var notes = []
	for l in [hud.water_label, hud.temp_label, hud.time_label]:
		var size: int = l.label_settings.font_size if l.label_settings else 16
		ok = ok and l.is_visible_in_tree() and size >= 24 and l.text.length() > 2
		notes.append("%s(%dpx)" % [l.text, size])
	rec("R-22", ok, ", ".join(notes))


func t_r30() -> void:
	await start()
	var oasis = first_of("Oases")
	var p = pl()
	var c = oasis.global_position
	put(c.x + oasis.reach + 1.5, c.z)
	await fr(2)
	p.water.water = 30.0
	key(KEY_E, true)
	await fr(90)
	key(KEY_E, false)
	await fr(2)
	var cancelled = p.water.water < 31.0
	p.water.water = 30.0
	key(KEY_E, true)
	await fr(185)
	key(KEY_E, false)
	await fr(2)
	var gain = p.water.water - 30.0
	rec("R-30", absf(gain - 50.0) <= 5.0 and cancelled, "縁から 1.5 m で 3 秒長押し → +%.1f。1.5 秒で離すと中断=%s" % [gain, cancelled])


func t_r31() -> void:
	var g = game()
	var p = pl()
	g.rain.set_raining(true)
	p.water.water = 40.0
	await fr(300)
	var rate = (p.water.water - 40.0) / 5.0
	var drops = g.rain.drops.emitting
	g.rain.set_raining(false)
	rec("R-31", absf(rate - 1.0) <= 0.1 and drops, "雨の演出=%s、%.2f/秒 増える" % [drops, rate])


func t_r32() -> void:
	var cacti = game().get_node("Spawners/Cacti").get_children()
	var p = pl()
	var cfg_c: Dictionary = cfg().data["cactus"]
	var chance0: float = cfg_c["chance"]
	# 当たり (確率を 1 にして) と外れ (0 にして) の両方を確かめる
	var results = []
	for k in 2:
		cfg_c["chance"] = 1.0 if k == 0 else 0.0
		var c = cacti[k]
		put(c.global_position.x + 1.5, c.global_position.z)
		await fr(2)
		p.water.water = 50.0
		key(KEY_E, true)
		await fr(3)
		key(KEY_E, false)
		await fr(3)
		results.append(p.water.water - 50.0)
		results.append(c.can_interact(p))
	cfg_c["chance"] = chance0
	var ok: bool = absf(results[0] - 20.0) <= 2.0 and absf(results[2]) < 0.05 and results[1] == false and results[3] == false
	rec("R-32", ok and absf(chance0 - 0.5) < 0.001, "当たり +%.1f、外れ +%.1f、2 回目は調べられない=%s、確率 %.2f" % [results[0], results[2], not results[1], chance0])


func t_r40_r41() -> void:
	await start()
	var p = pl()
	var bottle = first_of("Bottles")
	var path = game().get_path_to(bottle)
	put(bottle.global_position.x + 1.0, bottle.global_position.z)
	await fr(2)
	key(KEY_E, true)
	await fr(3)
	key(KEY_E, false)
	await fr(3)
	var gone = game().get_node_or_null(path) == null
	rec("R-40", gone and p.has_bottle, "拾うと持ち物になる=%s、マップから消える=%s（2 台は multi_check）" % [p.has_bottle, gone])
	var oasis = first_of("Oases")
	put(oasis.global_position.x + oasis.reach + 1.0, oasis.global_position.z)
	await fr(2)
	key(KEY_E, true)
	await fr(185)
	key(KEY_E, false)
	var filled = p.bottle_water
	put(oasis.global_position.x + 120.0, oasis.global_position.z)
	await fr(2)
	p.water.water = 40.0
	key(KEY_Q, true)
	await fr(2)
	key(KEY_Q, false)
	await fr(2)
	var gain = p.water.water - 40.0
	rec("R-41", filled >= cfg().num("bottle.capacity") - 0.01 and gain > 20.0, "オアシスでくむ %.0f、120 m 離れて Q で +%.1f" % [filled, gain])


func t_r42() -> void:
	await start()
	var p = pl()
	var count = game().get_node("Spawners/Shoes").get_child_count()
	var shoes = first_of("Shoes")
	put(shoes.global_position.x + 1.0, shoes.global_position.z)
	await fr(2)
	var base = p.current_speed()
	key(KEY_E, true)
	await fr(3)
	key(KEY_E, false)
	await fr(2)
	var fast = p.current_speed()
	var left0 = p.shoes_left
	key(KEY_W, true)
	await fr(120)
	key(KEY_W, false)
	var used = left0 - p.shoes_left
	rec("R-42", fast / base >= 1.3 - 0.001 and absf(left0 - 300.0) < 0.1 and absf(used - 2.0) < 0.1 and count == 5, "速さ %.2f 倍、耐久 %.0f 秒（2 秒歩いて %.2f 減る）、マップに %d 足（蟻地獄は対象外）" % [fast / base, left0, used, count])


func t_r43() -> void:
	var p = pl()
	var item = first_of("Parasols")
	put(item.global_position.x + 1.0, item.global_position.z)
	await fr(2)
	key(KEY_E, true)
	await fr(3)
	key(KEY_E, false)
	await fr(2)
	game().day.running = false
	game().day.set_hour(12.0)
	p.water.water = 80.0
	await fr(300)
	var closed = (80.0 - p.water.water) / 5.0
	key(KEY_R, true)
	await fr(2)
	key(KEY_R, false)
	p.water.water = 80.0
	await fr(300)
	var opened = (80.0 - p.water.water) / 5.0
	var cover = game().hud.parasol_cover
	var tex = (cover as TextureRect).texture
	game().day.running = true
	rec("R-43", p.parasol_open and absf(opened / closed - 0.5) < 0.02 and cover.visible and tex != null, "差すと減り %.3f → %.3f（%.2f 倍）、上の覆い=%s" % [closed, opened, opened / closed, cover.visible])


func t_r50() -> void:
	await start()
	var p = pl()
	put(1994.0, 0.0)
	await fr(3)
	var before = p.state
	put(1996.0, 0.0)
	await fr(3)
	rec("R-50", before == PLAYING and p.state == ESCAPED and game().result.visible, "1994 m では脱出しない、1996 m で脱出（結果=%s）" % game().result.visible)


func t_r51() -> void:
	await start()
	var p = pl()
	var base = first_of("BaseEntrance")
	put(base.global_position.x + base.reach + 1.5, base.global_position.z)
	await fr(2)
	key(KEY_E, true)
	await fr(100)
	var mid = p.state
	await fr(30)
	key(KEY_E, false)
	await fr(3)
	rec("R-51", mid == PLAYING and p.state == ESCAPED, "入口の 1.5 m 先で E 長押し 2 秒で脱出（1.7 秒ではまだ=%s）" % (mid == PLAYING))


func t_r52_r53() -> void:
	await start()
	var p = pl()
	p.has_bottle = true
	put(300.0, 300.0)
	var taunts0 = game().old_man.taunt_count
	p.water.water = 0.0
	p.water.health = 0.05
	await fr(5)
	var banner = game().hud.banner_label
	var shown = banner.visible and banner.text.contains("脱水")
	await fr(170)
	var still_dead = p.state == DEAD
	await fr(20)
	var at_start = Vector2(p.position.x, p.position.z).length() < 4.0
	var reset_ok = absf(p.water.water - 100.0) < 0.5 and not p.has_bottle
	rec("R-52", shown and still_dead and at_start and reset_ok, "死因の表示=%s（%s）、3 秒は待つ=%s、スタートに戻る=%s、水分と持ち物が初期=%s" % [shown, banner.text, still_dead, at_start, reset_ok])
	var t1 = game().old_man.taunt_count
	rec("R-53", t1 == taunts0 + 1 and game().old_man.last_line != "", "戻ると煽る: 「%s」" % game().old_man.last_line)


func t_r54() -> void:
	await start()
	var g = game()
	var seed0 = g.seed_value
	put(1996.0, 0.0)
	await fr(3)
	var shown = g.result.visible
	g.result.restart_button.pressed.emit()
	await fr(5)
	rec("R-54", shown and not g.result.visible and g.seed_value != seed0 and pl().state == PLAYING, "全員脱出で結果=%s、ボタンで新しいマップ（種 %d → %d）" % [shown, seed0, g.seed_value])


func t_r61() -> void:
	await start()
	var g = game()
	var s = g.seed_value
	var a = _item_positions()
	g.start_round(s, [], [], 12.0, false)
	await fr(2)
	var b = _item_positions()
	var worst = 0.0
	for k in a:
		worst = maxf(worst, (a[k] as Vector3).distance_to(b.get(k, Vector3(INF, INF, INF))))
	rec("R-61", a.size() > 50 and a.size() == b.size() and worst <= 0.1, "同じ種で %d 個の位置の差 最大 %.4f m（2 台は multi_check）" % [a.size(), worst])


func _item_positions() -> Dictionary:
	var out = {}
	for s in game().get_node("Spawners").get_children():
		for c in s.get_children():
			out[str(c.name)] = (c as Node3D).global_position
	return out


func t_r64() -> void:
	var p = pl()
	var n0 = p.whistle.blow_count
	key(KEY_V, true)
	await fr(2)
	key(KEY_V, false)
	await fr(2)
	rec("R-64", p.whistle.blow_count == n0 + 1 and absf(p.whistle.max_distance - 150.0) < 0.1 and p.whistle.stream != null, "V で鳴る（3D の音、%.0f m まで）" % p.whistle.max_distance)


func t_r80() -> void:
	var p = pl()
	var tris = 0
	for m in p.model.find_children("*", "MeshInstance3D", true, false):
		var mesh = (m as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var arr = mesh.surface_get_arrays(i)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			tris += ((idx as PackedInt32Array).size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	game().day.set_hour(12.0)
	var shadow = game().day.sun.shadow_enabled
	var hr = game().terrain.height_range(500.0)
	rec("R-80", tris <= 5000 and shadow and hr.y - hr.x > 3.0, "主人公 %d 三角形、影=%s、起伏 %.1f m" % [tris, shadow, hr.y - hr.x])


func t_r82() -> void:
	await fr(2)
	var g = game()
	var p = pl()
	var ok = g.wind.playing and (g.wind.stream as AudioStreamOggVorbis).loop and p.footsteps.stream != null and p.whistle.stream != null and p._sounds.has("drink")
	rec("R-82", ok, "風が鳴る=%s（ループ）、足音・口笛・水を飲む音がある" % g.wind.playing)
	var m = g.music
	rec("R-81", m.playing and (m.stream as AudioStreamOggVorbis).loop, "曲がループで流れる=%s（つなぎ目は run_grade.sh の R-81b）" % m.playing)


func t_r83() -> void:
	var credits = FileAccess.get_file_as_string("res://CREDITS.md")
	var missing = []
	for f in _find_files("res://assets/audio", ".ogg"):
		if not credits.contains(f.get_file()):
			missing.append(f.get_file())
	rec("R-83", credits != "" and missing.is_empty(), "CREDITS.md に無い音 %s" % [missing])


## 自動読み込み (Config) は --script では名前で使えないので、ノードから取る
func cfg() -> Node:
	return root.get_node("Config")


func temp_at(h: float) -> float:
	return load("res://scripts/temperature.gd").at_hour(h)
