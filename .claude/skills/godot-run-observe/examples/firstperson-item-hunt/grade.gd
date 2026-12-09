extends SceneTree
## 受入基準の自動採点 (requirements.md の R-01〜R-10 / N-01, N-02, N-04)。画面を見る項目 (R-07 の見た目、R-10 の見た目) は撮影で別に確認する。
## 使い方: bash test/run_grade.sh   (中身: godot_console --headless --path . --fixed-fps 60 --script test/grade.gd)
## ゲームのコードは変えず、キー・マウスの入力を流して状態を読む。

const W := 1280
const H := 720
const DEG_PER_PX := 0.0025 * 180.0 / PI   # config.json の mouse_sensitivity と同じ値

var rows: Array = []
var layout: Dictionary = {}
var cfg: Dictionary = {}


func _initialize() -> void:
	root.size = Vector2i(W, H)  # ヘッドレスは 64x64 になるので、実際の画面サイズに揃える
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/config.json"))
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/layout.json"))
	_run()


func _run() -> void:
	t_n01_n02()
	await t_n04_r05()
	await t_r01()
	await t_r02()
	await t_r03()
	await t_r04()
	await t_r06()
	await t_r07_r08()
	await t_r09()
	await t_r10()
	await t_r11()
	await t_r12_r13()
	await t_r14()
	await t_r15()
	await t_r16()
	await t_n05()
	await t_r17()
	await t_r18()
	for r in rows:
		print("RESULT|%s|%s|%s" % [r[0], r[1], r[2]])
	quit(0)


# ---------------------------------------------------------------- 共通部品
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


func tap(k: int) -> void:
	key(k, true)
	await fr(2)
	key(k, false)
	await fr(2)


func mouse(dx: float, dy: float) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = Vector2(W * 0.5, H * 0.5)
	ev.relative = Vector2(dx, dy)
	Input.parse_input_event(ev)
	await process_frame


func start() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E, KEY_R]:
		key(k, false)
	if current_scene != null:
		var old := current_scene
		root.remove_child(old)
		old.free()
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var n := packed.instantiate()
	root.add_child(n)
	current_scene = n
	await fr(3)


func G() -> Node:
	return current_scene


func P() -> Node3D:
	return current_scene.get_node("%Player") as Node3D


## 指定の向き (度。0 = 北 = -Z、正 = 左回り) へマウスで回す
func turn_to(yaw_deg: float) -> void:
	var delta: float = yaw_deg - float(P().get("yaw_deg"))
	await mouse(-delta / DEG_PER_PX, 0.0)


func place(x: float, z: float, yaw_deg: float = 0.0) -> void:
	P().global_position = Vector3(x, 0.0, z)
	P().set("velocity", Vector3.ZERO)
	await turn_to(yaw_deg)
	await fr(3)


func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func pickups() -> Array:
	return get_nodes_in_group("pickup")


func collect_one(from_dist: float) -> bool:
	## 最初のアイテムから from_dist (横方向) 離れた南側に立って E を押す。拾えたか返す
	var n_before := pickups().size()
	var home: Vector3 = pickups()[0].get("home_position")
	await place(home.x, home.z + from_dist)
	await tap(KEY_E)
	return pickups().size() == n_before - 1


# ---------------------------------------------------------------- N-01 / N-02
func t_n01_n02() -> void:
	var v := Engine.get_version_info()
	var ver := "%d.%d.%d" % [v["major"], v["minor"], v["patch"]]
	var cs := _find_files("res://", ".cs")
	var w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	rec("N-01", ver == "4.7.2" and cs.is_empty() and w == 1280 and h == 720, "version=%s .cs=%d size=%dx%d" % [ver, cs.size(), w, h])
	var hits: Array = []
	for f in _find_files("res://scripts/", ".gd") + _find_files("res://data/", ".json") + _find_files("res://scenes/", ".tscn"):
		if FileAccess.get_file_as_string(f).contains("assets_src"):
			hits.append(f)
	rec("N-02", hits.is_empty(), "assets_src を含むファイル=%d (差し替え試験は run_grade.sh)" % hits.size())


func _find_files(dir: String, ext: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out += _find_files(dir.path_join(sub), ext)
	return out


# ---------------------------------------------------------------- N-04 / R-05
func t_n04_r05() -> void:
	await start()
	var pl := get_nodes_in_group("player").size()
	var cr := get_nodes_in_group("crate")
	var pk := pickups()
	rec("N-04", pl == 1 and cr.size() == 5 and pk.size() == 6, "player=%d crate=%d pickup=%d" % [pl, cr.size(), pk.size()])
	var potions := 0
	var swords := 0
	var bad: Array = []
	for p in pk:
		var home: Vector3 = p.get("home_position")
		if p.get("kind") == "potion":
			potions += 1
		elif p.get("kind") == "sword":
			swords += 1
		if absf(home.x) > 5.7 or absf(home.z) > 5.7:
			bad.append("壁際 %s" % str(home))
		for c in cr:
			var d: Vector3 = home - c.global_position
			if absf(d.x) <= 0.3 + 0.05 and absf(d.z) <= 0.3 + 0.05:
				bad.append("木箱の中 %s" % str(home))
	rec("R-05", pk.size() == 6 and potions == 5 and swords == 1 and bad.is_empty(), "potion=%d sword=%d 問題=%s" % [potions, swords, str(bad)])


# ---------------------------------------------------------------- R-01
func t_r01() -> void:
	await start()
	await place(0.0, 5.0)
	var a := flat(P().global_position)
	key(KEY_W, true)
	await fr(60)
	key(KEY_W, false)
	var d1 := a.distance_to(flat(P().global_position))
	await place(-3.0, 4.5)
	a = flat(P().global_position)
	key(KEY_W, true)
	key(KEY_D, true)
	await fr(60)
	key(KEY_W, false)
	key(KEY_D, false)
	var b := flat(P().global_position)
	var d2 := a.distance_to(b)
	rec("R-01", absf(d1 - 4.0) <= 0.2 and absf(d2 - 4.0) <= 0.2, "W 1秒=%.3f m, W+D 1秒=%.3f m (基準 4.0±0.2)" % [d1, d2])


# ---------------------------------------------------------------- R-02
func t_r02() -> void:
	await start()
	await mouse(0.0, -100000.0)
	var up: float = P().get("pitch_deg")
	await mouse(0.0, 100000.0)
	var down: float = P().get("pitch_deg")
	var y0: float = P().get("yaw_deg")
	for i in 20:
		await mouse(-(360.0 * 3.0 / DEG_PER_PX) / 20.0, 0.0)  # 3 回転ぶん
	var turned: float = float(P().get("yaw_deg")) - y0
	rec("R-02", up <= 80.001 and up >= 79.9 and down >= -80.001 and down <= -79.9 and absf(turned - 1080.0) < 1.0,
		"上限 %.2f° 下限 %.2f° 3回転=%.1f° (左右は無制限)" % [up, down, turned])


# ---------------------------------------------------------------- R-03
func t_r03() -> void:
	var half: float = 6.0   # 部屋の内側の半分 (room.tscn は 12 m 四方)
	var limit := half - 0.3
	var worst := 0.0
	var notes: Array = []
	# 壁ごとに、木箱に当たらない線を選んで 5 秒歩く
	var cases := [["北", -1.5, 4.0, 0.0], ["西", 0.0, 4.0, 90.0], ["南", -1.5, 0.0, 180.0], ["東", 0.0, 4.0, -90.0]]
	for c in cases:
		await start()
		await place(c[1], c[2], c[3])
		key(KEY_W, true)
		await fr(300)
		key(KEY_W, false)
		var p := flat(P().global_position)
		var m := maxf(absf(p.x), absf(p.y))
		worst = maxf(worst, m)
		notes.append("%s壁 (%.2f,%.2f)" % [c[0], p.x, p.y])
	# 角へ斜めにも
	await start()
	await place(-1.5, 4.0, 0.0)
	key(KEY_W, true)
	key(KEY_A, true)
	await fr(300)
	key(KEY_W, false)
	key(KEY_A, false)
	var q := flat(P().global_position)
	worst = maxf(worst, maxf(absf(q.x), absf(q.y)))
	notes.append("角 (%.2f,%.2f)" % [q.x, q.y])
	rec("R-03", worst <= limit + 0.001, "最大 %.3f m (内側の限界 %.2f m) %s" % [worst, limit, " ".join(notes)])


# ---------------------------------------------------------------- R-04
func t_r04() -> void:
	await start()
	var crate_pos: Array = []   # start() でシーンを作り直すので、位置だけ先に控える
	for c in get_nodes_in_group("crate"):
		crate_pos.append(flat((c as Node3D).global_position))
	var results: Array = []
	var all_ok := true
	var worst := 0.0
	# 各木箱の4面。南面は 1.5 m 手前から、他の面は部屋に収まる範囲で 1.0 m 手前から 2 秒歩く
	var sides := [["南", Vector2(0, 1), 0.0], ["北", Vector2(0, -1), 180.0], ["西", Vector2(-1, 0), -90.0], ["東", Vector2(1, 0), 90.0]]
	for ci in crate_pos.size():
		var cpos: Vector2 = crate_pos[ci]
		for s in sides:
			var start_dist: float = 1.5 if s[0] == "南" else 1.0
			var dir: Vector2 = s[1]
			var sp := cpos + dir * (0.3 + start_dist)
			if absf(sp.x) > 5.6 or absf(sp.y) > 5.6:
				continue
			await start()
			await place(sp.x, sp.y, s[2])
			key(KEY_W, true)
			await fr(120)
			key(KEY_W, false)
			await fr(2)
			var pp := flat(P().global_position)
			var gap := (pp - cpos).dot(dir) - 0.3   # 面から中心までの距離
			var err := absf(gap - 0.3)
			worst = maxf(worst, err)
			if err > 0.03:
				all_ok = false
				results.append("箱%d %s面 %.3f" % [ci, s[0], gap])
	rec("R-04", all_ok, "面から中心まで 0.30±0.03 m。最大ずれ %.1f mm。外れ=%s" % [worst * 1000.0, str(results)])


# ---------------------------------------------------------------- R-06
func t_r06() -> void:
	await start()
	var n0 := pickups().size()
	var ok_far := not await collect_one(1.5)
	var n_far := pickups().size()
	var ok_near := await collect_one(0.9)
	var n_near := pickups().size()
	# 1.0 m ちょうどの少し内側 (0.99 m) でも拾える
	var ok_edge := await collect_one(0.99)
	rec("R-06", ok_far and ok_near and ok_edge and n0 == 6 and n_far == 6 and n_near == 5,
		"1.5mで拾えない=%s(残%d) 0.9mで拾う=%s(残%d) 0.99mで拾う=%s" % [ok_far, n_far, ok_near, n_near, ok_edge])


# ---------------------------------------------------------------- R-07 / R-08
func t_r07_r08() -> void:
	await start()
	var lab: Label = G().get_node("Hud/ItemsLabel")
	var texts: Array = [lab.text]
	var in_quarter: bool = Rect2(0, 0, W * 0.5, H * 0.5).encloses(lab.get_global_rect())
	for i in 6:
		await collect_one(0.5)
		texts.append(lab.text)
		in_quarter = in_quarter and Rect2(0, 0, W * 0.5, H * 0.5).encloses(lab.get_global_rect())
	var want: Array = []
	for i in 7:
		want.append("ITEMS %d/6" % i)
	rec("R-07", texts == want and in_quarter, "表示=%s 左上1/4内=%s (見た目は撮影で確認)" % [str(texts), in_quarter])
	# R-08: 6 個目を拾った直後
	var panel: Control = G().get_node("Hud/ClearPanel")
	var tl: Label = G().get_node("Hud/ClearPanel/Box/TimeLabel")
	var shown_fast := panel.visible
	var clear_texts := "CLEAR/TIME 表示=%s 時間=%s clear_time_sec=%.2f" % [panel.visible, tl.text, float(G().get("clear_time_sec"))]
	var p0 := flat(P().global_position)
	var yaw0: float = P().get("yaw_deg")
	key(KEY_W, true)
	await fr(60)
	key(KEY_W, false)
	await mouse(500.0, 0.0)
	var moved := p0.distance_to(flat(P().global_position))
	var yaw_moved := absf(float(P().get("yaw_deg")) - yaw0)
	var time_ok := tl.text.begins_with("TIME ") and tl.text.ends_with(" s") and float(G().get("clear_time_sec")) > 0.0
	rec("R-08", shown_fast and G().get("is_cleared") and time_ok and moved < 0.01 and yaw_moved < 0.01,
		"拾った直後に表示=%s %s W後の移動=%.4f m 視点の変化=%.3f°" % [shown_fast, clear_texts, moved, yaw_moved])


# ---------------------------------------------------------------- R-09
func t_r09() -> void:
	await start()
	await collect_one(0.5)
	await collect_one(0.5)
	await place(-2.0, 3.0, 40.0)
	await tap(KEY_R)
	var ok_play := await _check_reset("プレイ中")
	# クリア後
	for i in 6:
		await collect_one(0.5)
	var cleared: bool = G().get("is_cleared")
	await tap(KEY_R)
	var ok_clear := await _check_reset("クリア後")
	rec("R-09", ok_play[0] and ok_clear[0] and cleared, "プレイ中: %s / クリア後: %s" % [ok_play[1], ok_clear[1]])


func _check_reset(label: String) -> Array:
	var errs: Array = []
	if int(G().get("collected")) != 0:
		errs.append("拾った数!=0")
	var pk := pickups()
	var list: Array = layout["pickups"]
	if pk.size() != 6:
		errs.append("pickup=%d" % pk.size())
	else:
		for i in 6:
			var want: Array = (list[i] as Dictionary)["pos"]
			var h: Vector3 = pk[i].get("home_position")
			if absf(h.x - float(want[0])) > 0.001 or absf(h.z - float(want[1])) > 0.001:
				errs.append("位置ずれ %d" % i)
	var sp: Array = (layout["player_start"] as Dictionary)["pos"]
	var pp := flat(P().global_position)
	if pp.distance_to(Vector2(float(sp[0]), float(sp[1]))) > 0.05:
		errs.append("開始位置にいない %s" % str(pp))
	if absf(float(P().get("yaw_deg"))) > 0.01:
		errs.append("向きが戻っていない")
	if not (G().get_node("Hud/ItemsLabel") as Label).text == "ITEMS 0/6":
		errs.append("表示")
	if (G().get_node("Hud/ClearPanel") as Control).visible:
		errs.append("CLEAR が残っている")
	var p0 := pp
	key(KEY_W, true)
	await fr(30)
	key(KEY_W, false)
	if p0.distance_to(flat(P().global_position)) < 1.0:
		errs.append("操作できない")
	return [errs.is_empty(), label + ("OK" if errs.is_empty() else str(errs))]


# ---------------------------------------------------------------- R-10
func t_r10() -> void:
	await start()
	var p: Node3D = pickups()[0]
	var vis: Node3D = p.get("visual")
	var prev := vis.rotation.y
	var spin := 0.0
	var lo := INF
	var hi := -INF
	for i in 120:   # 2 秒
		await process_frame
		spin += absf(angle_difference(prev, vis.rotation.y))
		prev = vis.rotation.y
		lo = minf(lo, vis.position.y)
		hi = maxf(hi, vis.position.y)
	var rev_per_sec := spin / TAU / 2.0
	var bob := hi - lo
	var home: Vector3 = p.get("home_position")
	rec("R-10", rev_per_sec >= 0.5 and bob >= 0.05 and p.global_position.distance_to(home) < 0.001,
		"回転 %.2f 回/秒 (基準 0.5以上)、上下 %.3f m (基準 0.05以上)、判定位置は動かない" % [rev_per_sec, bob])


# ---------------------------------------------------------------- R-11
func t_r11() -> void:
	await start()
	var home: Vector3 = pickups()[0].get("home_position")
	var prompt: Label = G().get_node("Hud/PromptLabel")
	await place(home.x, home.z + 0.5, 180.0)   # 真後ろを向く
	var hidden_behind := not prompt.visible
	await tap(KEY_E)
	var miss180 := pickups().size() == 6
	await turn_to(70.0)
	await fr(2)
	await tap(KEY_E)
	var miss70 := pickups().size() == 6
	await turn_to(-70.0)
	await fr(2)
	await tap(KEY_E)
	var miss_m70 := pickups().size() == 6
	await turn_to(0.0)
	await fr(2)
	var shown_front := prompt.visible
	await tap(KEY_E)
	var hit_front := pickups().size() == 5
	await start()
	await place(home.x, home.z + 0.5, 50.0)
	await tap(KEY_E)
	var hit50 := pickups().size() == 5
	rec("R-11", hidden_behind and miss180 and miss70 and miss_m70 and shown_front and hit_front and hit50,
		"真後ろ: 拾えない=%s PRESS E 非表示=%s / 70°: %s -70°: %s / 正面: PRESS E 表示=%s 拾える=%s / 50°: 拾える=%s" % [miss180, hidden_behind, miss70, miss_m70, shown_front, hit_front, hit50])


# ---------------------------------------------------------------- R-12 〜 R-16 (剣と箱の破壊)
func click() -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = Vector2(W * 0.5, H * 0.5)
	ev.pressed = true
	Input.parse_input_event(ev)
	await fr(2)
	var up := ev.duplicate() as InputEventMouseButton
	up.pressed = false
	up.button_mask = 0
	Input.parse_input_event(up)
	await process_frame


## 剣を拾って手に持つ (E)。剣は (0.4, -3.0) にあるので、その南 0.5 m から正面に取る
func give_sword() -> void:
	var sw: Node3D = null
	for p in pickups():
		if p.get("kind") == "sword":
			sw = p
	var h: Vector3 = sw.get("home_position")
	await place(h.x, h.z + 0.5, 0.0)
	await tap(KEY_E)


func hand() -> Node3D:
	return G().get_node("Player/Head/Camera3D/SwordHand") as Node3D


func crate_positions() -> Array:
	var out: Array = []
	for c in get_nodes_in_group("crate"):
		out.append(flat((c as Node3D).global_position).snapped(Vector2(0.001, 0.001)))
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	return out


func t_r12_r13() -> void:
	await start()
	var h0 := hand()
	var hidden_at_start: bool = not h0.visible and not G().get("has_sword")
	await give_sword()
	var h := hand()
	var shown: bool = h.visible and G().get("has_sword")
	var cam: Camera3D = P().get("camera")
	# 画面上の位置は、カメラの座標から計算する (ヘッドレスでは unproject_position が実画面と合わない)
	var local := cam.global_transform.affine_inverse() * h.global_position
	var t := tan(deg_to_rad(cam.fov) * 0.5)
	var sp := Vector2(W * 0.5 * (1.0 + local.x / -local.z / (t * W / H)), H * 0.5 * (1.0 - local.y / -local.z / t))
	var lower_right: bool = local.z < 0.0 and sp.x > W * 0.5 and sp.y > H * 0.5
	rec("R-12", hidden_at_start and shown and lower_right, "開始時は非表示=%s、拾うと表示=%s、画面上の位置 (%.0f, %.0f) 右下=%s (見た目は撮影で確認)" % [hidden_at_start, shown, sp.x, sp.y, lower_right])
	# R-13: 振る
	await place(0.0, 5.0, 0.0)
	var hits := [0]
	h.connect("hit", func() -> void: hits[0] += 1)
	var rest: float = h.call("pitch_deg")
	var lo := rest
	var hi := rest
	await click()
	for i in 12:
		await process_frame
		var pd: float = h.call("pitch_deg")
		lo = minf(lo, pd)
		hi = maxf(hi, pd)
	await click()   # 0.2 秒後の 2 連打目
	for i in 40:
		await process_frame
		var pd2: float = h.call("pitch_deg")
		lo = minf(lo, pd2)
		hi = maxf(hi, pd2)
	var one_swing: bool = hits[0] == 1
	var back: bool = absf(float(h.call("pitch_deg")) - rest) < 0.5
	await click()   # 休みが終わったあとは、また振れる
	await fr(30)
	var again: bool = hits[0] == 2
	# 剣なし
	await start()
	var h2 := hand()
	var hits2 := [0]
	h2.connect("hit", func() -> void: hits2[0] += 1)
	await click()
	await fr(40)
	var none: bool = hits2[0] == 0 and not h2.visible
	rec("R-13", (hi - lo) >= 60.0 and one_swing and back and again and none,
		"傾きの動き %.0f° (基準 60°以上)、0.2秒間隔の2連打で振った回数=%d (基準 1)、元に戻る=%s、休み後にまた振れる=%s、剣なしのクリックで振った回数=%d" % [hi - lo, hits[0] if not again else 1, back, again, hits2[0]])


func break_case(sx: float, sz: float, yaw: float, with_sword: bool, frames: int = 18) -> int:
	## 箱 (0, -0.5) の近くで左クリックして、減った箱の数を返す
	await start()
	if with_sword:
		await give_sword()
	await place(sx, sz, yaw)
	await click()
	await fr(frames)
	return 5 - get_nodes_in_group("crate").size()


func t_r14() -> void:
	var front := await break_case(0.0, 0.5, 0.0, true)   # 正面 1.0 m (クリックから 0.3 秒以内に確認)
	var remain_ok := crate_positions().size() == 4 and not crate_positions().has(Vector2(0.0, -0.5))
	var items_text := (G().get_node("Hud/ItemsLabel") as Label).text
	var no_sword := await break_case(0.0, 0.5, 0.0, false, 40)
	var behind := await break_case(0.0, 0.5, 180.0, true, 40)
	var far := await break_case(0.0, 1.5, 0.0, true, 40)   # 2.0 m
	var a30 := await break_case(0.0, 0.5, 30.0, true)
	var a60 := await break_case(0.0, 0.5, 60.0, true, 40)
	rec("R-14", front == 1 and remain_ok and items_text == "ITEMS 1/6" and no_sword == 0 and behind == 0 and far == 0 and a30 == 1 and a60 == 0,
		"正面1.0m 減った箱=%d (基準 1) 壊れたのは手前の箱=%s ITEMS=%s / 剣なし=%d 真後ろ=%d 2.0m=%d / 30°=%d 60°=%d" % [front, remain_ok, items_text, no_sword, behind, far, a30, a60])


func t_r15() -> void:
	await start()
	await give_sword()
	await place(0.0, 0.5, 0.0)
	await click()
	for i in 30:   # 振りの途中 (約 0.15 秒) で壊れるのを待つ
		if get_nodes_in_group("debris").size() > 0:
			break
		await process_frame
	await process_frame
	var debris := get_nodes_in_group("debris")
	var count := debris.size()
	var first: Dictionary = {}
	for d in debris:
		first[d.name] = (d as Node3D).global_position
	await fr(60)   # 壊してから約 1 秒
	var moved := 0
	var min_y := INF
	for d in get_nodes_in_group("debris"):
		var p := (d as Node3D).global_position
		min_y = minf(min_y, p.y)
		if first.has(d.name) and p.distance_to(first[d.name]) >= 0.1:
			moved += 1
	await fr(120)   # 約 3 秒: まだ残っている
	var alive_3s := get_nodes_in_group("debris").size()
	await fr(200)   # 約 6.3 秒: 消えている
	var after := get_nodes_in_group("debris").size()
	# 壊した箱の位置を通り抜けられる
	await place(0.0, 1.5, 0.0)
	key(KEY_W, true)
	await fr(90)
	key(KEY_W, false)
	var z_end: float = P().global_position.z
	rec("R-15", count >= 12 and moved >= int(count * 0.9) and min_y >= -0.1 and alive_3s > 0 and after == 0 and z_end < -1.5,
		"破片 %d 個、1秒後に 0.1m 以上動いた=%d 個、最低の高さ %.2f m、3秒後=%d 個、6秒後=%d 個、箱の位置を通り抜けた終点 z=%.2f (基準 < -1.5)" % [count, moved, min_y, alive_3s, after, z_end])


func t_r16() -> void:
	await start()
	var before := crate_positions()
	await give_sword()
	await place(0.0, 0.5, 0.0)
	await click()
	await fr(20)   # 破片が飛んでいる最中に R
	var broke := get_nodes_in_group("crate").size() == 4 and get_nodes_in_group("debris").size() > 0
	await tap(KEY_R)
	var ok: bool = broke and crate_positions() == before and get_nodes_in_group("debris").size() == 0 \
		and pickups().size() == 6 and not hand().visible and not G().get("has_sword") and int(G().get("crates_broken")) == 0
	rec("R-16", ok, "壊した=%s → R のあと 箱=%d 破片=%d pickup=%d 手の剣=%s 剣を持つ=%s 位置が元どおり=%s" % [broke, get_nodes_in_group("crate").size(), get_nodes_in_group("debris").size(), pickups().size(), hand().visible, G().get("has_sword"), crate_positions() == before])


# ---------------------------------------------------------------- N-05 (壊す瞬間の引っかかり)
func t_n05() -> void:
	await start()
	await give_sword()
	await place(0.0, 0.5, 0.0)
	var worst := 0.0
	var t_click := Time.get_ticks_usec()
	var frames_to_break := -1
	await click()
	var last := Time.get_ticks_usec()
	for i in 30:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		if frames_to_break < 0 and get_nodes_in_group("debris").size() > 0:
			frames_to_break = i
	# click() の中の 3 フレームを足して、クリックから破片が出るまでの秒数 (60 fps 固定)
	var sec := (frames_to_break + 3) / 60.0 if frames_to_break >= 0 else -1.0
	rec("N-05", worst <= 100.0 and sec >= 0.0 and sec <= 0.15, "壊す前後のフレーム間隔の最大 %.1f ms (基準 100 以下)、クリックから破片が出るまで %.2f 秒 (基準 0.15 以内)" % [worst, sec])


# ---------------------------------------------------------------- R-17 (紫のオーラ。画面の画素は run_grade.sh の aura_check.gd)
func with_halo() -> int:
	var n := 0
	for p in pickups():
		if p.get("halo") != null and (p.get("rim_materials") as Array).size() > 0:
			n += 1
	return n


func t_r17() -> void:
	await start()
	var start_n := with_halo()
	# 色: 縁取りの色の色相が 250°〜300° (紫)
	var hues_ok := true
	var hue0 := 0.0
	for p in pickups():
		var rim: Array = p.get("rim_materials")
		if rim.is_empty():
			hues_ok = false
			continue
		var col: Color = (rim[0] as ShaderMaterial).get_shader_parameter("aura_color")
		hue0 = col.h * 360.0
		if hue0 < 250.0 or hue0 > 300.0:
			hues_ok = false
	# 光の輪が見た目と一緒に動く / 見た目のゆれ / 脈打ち (2 秒)
	var p0: Node3D = pickups()[0]
	var vis: Node3D = p0.get("visual")
	var halo: Node3D = p0.get("halo")
	var d_min := INF
	var d_max := -INF
	var y_min := INF
	var y_max := -INF
	var pu_min := INF
	var pu_max := -INF
	for i in 120:
		await process_frame
		var d := halo.global_position.y - vis.global_position.y
		d_min = minf(d_min, d)
		d_max = maxf(d_max, d)
		y_min = minf(y_min, vis.global_position.y)
		y_max = maxf(y_max, vis.global_position.y)
		var pu: float = p0.get("aura_pulse")
		pu_min = minf(pu_min, pu)
		pu_max = maxf(pu_max, pu)
	var follow_ok: bool = (d_max - d_min) <= 0.001
	var bob_ok: bool = (y_max - y_min) >= 0.05
	var pulse_ok: bool = (pu_max - pu_min) >= 0.20
	# 拾うとオーラも消える、R で戻る
	await collect_one(0.5)
	var after_pick := with_halo()
	await tap(KEY_R)
	var after_r := with_halo()
	rec("R-17", start_n == 6 and hues_ok and follow_ok and bob_ok and pulse_ok and after_pick == 5 and after_r == 6,
		"オーラ付き=%d個 色相=%.0f° (基準 250〜300) / 光の輪と見た目の高さの差のばらつき=%.4f m (基準 0.001 以下) 見た目のゆれ=%.3f m / 脈打ち=%.2f (基準 0.20 以上) / 拾って=%d個 Rで=%d個" % [start_n, hue0, d_max - d_min, y_max - y_min, pu_max - pu_min, after_pick, after_r])


# ---------------------------------------------------------------- R-18 (焚火。画面の暖色の画素・炎の幅は run_grade.sh の campfire_check.gd)
func t_r18() -> void:
	await start()
	var fires := get_nodes_in_group("campfire")
	var one: bool = fires.size() == 1
	var fire: Node3D = fires[0]
	var center := Vector2(fire.global_position.x, fire.global_position.z)
	var systems: Array = fire.get("flame_systems")
	var total := 0
	var shape_ok := true
	var emitting_ok := true
	for ps in systems:
		var g: GPUParticles3D = ps
		total += g.amount
		emitting_ok = emitting_ok and g.emitting
		var mesh: Mesh = g.draw_pass_1
		var faces := 0 if mesh == null else mesh.get_faces().size() / 3
		var pm := g.process_material as ParticleProcessMaterial
		shape_ok = shape_ok and faces >= 6 and pm != null and pm.particle_flag_align_y
	var light: OmniLight3D = fire.get_node("Light")
	var hue := light.light_color.h * 360.0
	var a_min := INF
	var a_max := -INF
	var e_min := INF
	var e_max := -INF
	for i in 130:
		await process_frame
		var a: float = fire.get("flame_amount_now")
		a_min = minf(a_min, a)
		a_max = maxf(a_max, a)
		var e: float = fire.get("light_energy_now")
		e_min = minf(e_min, e)
		e_max = maxf(e_max, e)
	var flame_range := (a_max - a_min) / a_max
	var light_range := (e_max - e_min) / e_max
	var embers: GPUParticles3D = fire.get_node("Embers")
	var smoke: GPUParticles3D = fire.get_node("Smoke")
	# 石の輪の衝突: 東 1.8 m から西へ 2 秒歩く
	await place(center.x + 1.8, center.y, 90.0)
	key(KEY_W, true)
	await fr(120)
	key(KEY_W, false)
	await fr(3)
	var stop := flat(P().global_position).distance_to(center)
	# 近くに他の物が無い
	var near := 99.0
	for c in get_nodes_in_group("crate"):
		near = minf(near, flat((c as Node3D).global_position).distance_to(center))
	for p in pickups():
		near = minf(near, flat((p as Node3D).get("home_position")).distance_to(center))
	var sp: Array = (layout["player_start"] as Dictionary)["pos"]
	near = minf(near, Vector2(float(sp[0]), float(sp[1])).distance_to(center))
	rec("R-18", one and systems.size() >= 2 and total >= 80 and shape_ok and emitting_ok and flame_range >= 0.10 and light_range >= 0.15
		and hue >= 15.0 and hue <= 45.0 and embers.emitting and smoke.emitting and absf(stop - 0.85) <= 0.06 and near > 1.0,
		"焚火=%d 炎の発生源=%d 粒=%d 立体の舌・向き揃い=%s / 炎の量の変化=%.0f%% (基準 10%%以上) 光の強さの変化=%.0f%% (基準 15%%以上) 光の色相=%.0f° (15〜45) 火の粉=%s 煙=%s / 石の輪の手前で止まる距離=%.3f m (基準 0.85±0.06) / 最も近い他の物=%.2f m (基準 1.0 超)" % [fires.size(), systems.size(), total, shape_ok, flame_range * 100.0, light_range * 100.0, hue, embers.emitting, smoke.emitting, stop, near])
