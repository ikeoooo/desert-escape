extends SceneTree
## 受入基準の自動採点ハーネス (00-common-spec.md の R-01〜R-10 / N-03 に対応)
## 使い方: godot_console --headless --path <プロジェクト> --fixed-fps 60 --script <このファイル> -- godogen|studios
## ゲームのコードには触れず、キー入力を流して状態を観察する。
## 状態の読み出しだけは実装ごとに違うため、P (godogen|studios) で切り替える。

var P := "godogen"
var rows: Array = []
const W := 1280.0
const H := 720.0
const CENTER := Vector2(640, 360)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		P = a[0]
	# ヘッドレスではルート画面が64x64になり、画面サイズを実行時に取る実装が壊れて見えるため、実際の起動サイズに揃える
	root.size = Vector2i(int(W), int(H))
	_run()


func _run() -> void:
	await t_r01()
	await t_r02()
	await t_r03_r09_n03()
	await t_r04_r06()
	await t_r05()
	await t_r07()
	await t_r08()
	await t_r10()
	for r in rows:
		print("RESULT|%s|%s|%s" % [r[0], r[1], r[2]])
	quit(0)


# ---------------------------------------------------------------- 共通部品
func rec(id: String, ok: bool, note: String, partial: bool = false) -> void:
	rows.append([id, ("PASS" if ok else ("PART" if partial else "FAIL")), note])


func press(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)


func fr(n: int) -> void:
	for i in n:
		await process_frame


func press_r() -> void:
	press(KEY_R, true)
	await process_frame
	press(KEY_R, false)
	await fr(4)


func M():
	return current_scene


func start() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_R]:
		press(k, false)
	if current_scene != null:
		var old := current_scene
		root.remove_child(old)
		old.free()
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var n := packed.instantiate()
	root.add_child(n)
	current_scene = n
	await fr(2)


func suppress() -> void:
	if P == "godogen":
		M().spawn_timer = 1.0e9
	else:
		M()._spawn_timer = 1.0e9


func hp() -> int:
	return M().hp if P == "godogen" else M()._hp


func set_hp(v: int) -> void:
	if P == "godogen":
		M().hp = v
	else:
		M()._hp = v


func score() -> int:
	return M().score if P == "godogen" else M()._score


func set_score(v: int) -> void:
	if P == "godogen":
		M().score = v
	else:
		M()._score = v


func over() -> bool:
	return M().game_over if P == "godogen" else M()._game_over


func elapsed() -> float:
	return M().elapsed if P == "godogen" else M()._elapsed


func player_pos() -> Vector2:
	return M().player_pos if P == "godogen" else M().get_node("World/Player").position


func set_player_pos(v: Vector2) -> void:
	if P == "godogen":
		M().player_pos = v
	else:
		M().get_node("World/Player").position = v


func player_radius() -> float:
	return M().PLAYER_RADIUS if P == "godogen" else M().get_node("World/Player").radius


func enemies() -> Array:
	var m = M()
	if P == "godogen":
		return m.enemies.duplicate()
	var out := []
	for c in m.get_node("World/Enemies").get_children():
		if not c.is_queued_for_deletion():
			out.append(c)
	return out


func bullets() -> Array:
	var m = M()
	if P == "godogen":
		return m.bullets.duplicate()
	var out := []
	for c in m.get_node("World/Bullets").get_children():
		if not c.is_queued_for_deletion():
			out.append(c)
	return out


func epos(e) -> Vector2:
	return e.pos if P == "godogen" else e.position


func bpos(b) -> Vector2:
	return b.pos if P == "godogen" else b.position


func bvel(b) -> Vector2:
	return b.vel if P == "godogen" else b.velocity


func clear_bullets() -> void:
	var m = M()
	if P == "godogen":
		m.bullets.clear()
	else:
		for c in m.get_node("World/Bullets").get_children():
			c.free()


func clear_enemies() -> void:
	var m = M()
	if P == "godogen":
		m.enemies.clear()
	else:
		for c in m.get_node("World/Enemies").get_children():
			c.free()


func spawn_at(pos: Vector2, spd: float):
	var m = M()
	if P == "godogen":
		m.spawn_enemy()
		var e = m.enemies.back()
		e.pos = pos
		e.speed = spd
		return e
	m._spawn_enemy()
	var ch = m.get_node("World/Enemies").get_children()
	var e2 = ch.back()
	e2.position = pos
	e2.speed = spd
	return e2


func touching_count() -> int:
	var n := 0
	for e in enemies():
		if epos(e).distance_to(player_pos()) <= 26.0:
			n += 1
	return n


func labels() -> Array:
	var out := []
	_collect(root, out)
	return out


func _collect(n: Node, out: Array) -> void:
	if n is Label and (n as Label).is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func outside(p: Vector2) -> bool:
	return p.x < 0.0 or p.x > W or p.y < 0.0 or p.y > H


# ---------------------------------------------------------------- R-01 移動と画面内
func t_r01() -> void:
	await start()
	suppress()
	var r := player_radius()
	var keys := {KEY_W: Vector2(0, -1), KEY_S: Vector2(0, 1), KEY_A: Vector2(-1, 0), KEY_D: Vector2(1, 0)}
	var dir_ok := true
	var notes := []
	for k in keys:
		set_player_pos(CENTER)
		await fr(1)
		var p0 := player_pos()
		press(k, true)
		await fr(30)
		press(k, false)
		var d := player_pos() - p0
		var v: Vector2 = keys[k]
		if d.dot(v) < 100.0 or absf(d.cross(v)) > 1.0:
			dir_ok = false
			notes.append("key%d d=%s" % [k, d])
	var clamp_ok := true
	var reached := 0
	for k in keys:
		set_player_pos(CENTER)
		press(k, true)
		for i in 240:
			await process_frame
			var p := player_pos()
			if p.x < r - 0.5 or p.x > W - r + 0.5 or p.y < r - 0.5 or p.y > H - r + 0.5:
				clamp_ok = false
				notes.append("out p=%s" % p)
		press(k, false)
		var q := player_pos()
		if q.x <= r + 2.0 or q.x >= W - r - 2.0 or q.y <= r + 2.0 or q.y >= H - r - 2.0:
			reached += 1
	rec("R-01", dir_ok and clamp_ok and reached == 4, "方向=%s 画面内=%s 壁到達=%d/4 %s" % [dir_ok, clamp_ok, reached, notes.slice(0, 2)])


# ---------------------------------------------------------------- R-02 自動射撃
func t_r02() -> void:
	await start()
	suppress()
	var tpos := CENTER + Vector2(300, 150)
	var seen := {}
	var count := 0
	var max_ang := 0.0
	for i in 600:
		if enemies().is_empty():
			spawn_at(tpos, 0.0)
		await process_frame
		for b in bullets():
			var id: int = b.get_instance_id()
			if not seen.has(id):
				seen[id] = true
				count += 1
				var want := (tpos - player_pos()).normalized()
				max_ang = maxf(max_ang, rad_to_deg(absf(bvel(b).normalized().angle_to(want))))
	clear_enemies()
	clear_bullets()
	await fr(2)
	var stray := 0
	for i in 180:
		await process_frame
		stray += bullets().size()
	rec("R-02", count >= 2 and count <= 40 and max_ang <= 10.0 and stray == 0,
		"10秒の発射数=%d 最大角度差=%.1f度 敵0体時の弾=%d" % [count, max_ang, stray])


# ---------------------------------------------------------------- R-03 / R-09 / N-03 自然プレイ60秒
func t_r03_r09_n03() -> void:
	await start()
	var seen := {}
	var spawn_frames: Array = []
	var sides := {"top": 0, "bottom": 0, "left": 0, "right": 0}
	var out_ok := true
	var first_in := ""
	var pending: Array = []
	var approach_checked := 0
	var approach_ok := 0
	var groups_note := ""
	for f in range(1, 3601):
		set_hp(5)
		await process_frame
		var pp := player_pos()
		for e in enemies():
			var id: int = e.get_instance_id()
			if seen.has(id):
				continue
			seen[id] = true
			spawn_frames.append(f)
			var p := epos(e)
			if not outside(p):
				out_ok = false
				if first_in == "":
					first_in = str(p)
			if p.y < 0.0:
				sides["top"] += 1
			elif p.y > H:
				sides["bottom"] += 1
			elif p.x < 0.0:
				sides["left"] += 1
			elif p.x > W:
				sides["right"] += 1
			pending.append([f + 60, e, p.distance_to(pp)])
		var keep: Array = []
		for pe in pending:
			if f >= pe[0]:
				if is_instance_valid(pe[1]) and enemies().has(pe[1]):
					approach_checked += 1
					if epos(pe[1]).distance_to(player_pos()) < pe[2]:
						approach_ok += 1
			else:
				keep.append(pe)
		pending = keep
		if f == 400:
			var g := M().get_tree()
			groups_note = "player=%d enemy=%d bullet=%d (参考: enemies=%d)" % [
				g.get_nodes_in_group("player").size(), g.get_nodes_in_group("enemy").size(),
				g.get_nodes_in_group("bullet").size(), g.get_nodes_in_group("enemies").size()]
	var all_sides: bool = sides["top"] > 0 and sides["bottom"] > 0 and sides["left"] > 0 and sides["right"] > 0
	rec("R-03", out_ok and all_sides and approach_checked > 0 and approach_ok == approach_checked,
		"湧き数=%d 画面外=%s(最初の例外=%s) 四辺=%s 接近=%d/%d" % [spawn_frames.size(), out_ok, first_in, sides, approach_ok, approach_checked])
	var early := 0
	var late := 0
	var min_gap := 9999
	for i in spawn_frames.size():
		var fv: int = spawn_frames[i]
		if fv < 600:
			early += 1
		if fv >= 3000:
			late += 1
		if i > 0:
			min_gap = mini(min_gap, fv - int(spawn_frames[i - 1]))
	var ratio := (float(late) / float(early)) if early > 0 else 0.0
	rec("R-09", early > 0 and ratio >= 1.3 and min_gap >= 12,
		"0-10秒の湧き=%d 50-60秒の湧き=%d 比=%.2f 最小間隔=%.2f秒" % [early, late, ratio, float(min_gap) / 60.0])
	rows.append(["N-03", "INFO", groups_note])


# ---------------------------------------------------------------- R-04 撃破とスコア / R-06 HUD
func t_r04_r06() -> void:
	await start()
	suppress()
	var s0 := score()
	var tpos := player_pos() + Vector2(250, 0)
	spawn_at(tpos, 0.0)
	var f := 0
	while enemies().size() > 0 and f < 180:
		await process_frame
		f += 1
	var s1 := score()
	var near := 0
	for b in bullets():
		if bpos(b).distance_to(tpos) < 20.0:
			near += 1
	await fr(3)
	var killed := enemies().is_empty()
	# 外れた弾ではスコアが増えない
	await start()
	suppress()
	spawn_at(player_pos() + Vector2(250, 0), 0.0)
	var w := 0
	while bullets().is_empty() and w < 90:
		await process_frame
		w += 1
	clear_enemies()
	await fr(150)
	var s_miss := score()
	rec("R-04", killed and s1 - s0 == 10 and near == 0 and s_miss == 0,
		"撃破=%s スコア差=%d 当たった弾の残り=%d 外れ時スコア=%d (撃破まで%dフレーム)" % [killed, s1 - s0, near, s_miss, f])
	# R-06: 撃破直後のHUDを見る (別の起動で再現)
	await start()
	suppress()
	spawn_at(player_pos() + Vector2(250, 0), 0.0)
	var g := 0
	while enemies().size() > 0 and g < 180:
		await process_frame
		g += 1
	await fr(3)
	var sc := score()
	var h := hp()
	var found := false
	var info := "ラベルなし"
	var reg := RegEx.new()
	reg.compile("\\d+")
	for l in labels():
		var ints := []
		for m in reg.search_all(l.text):
			ints.append(int(m.get_string()))
		if ints.has(sc) and ints.has(h):
			var gp: Vector2 = l.global_position
			info = "「%s」位置=%s" % [(l.text as String).replace("\n", " / "), gp]
			found = gp.x < W / 2.0 and gp.y < H / 2.0 and gp.x >= 0.0 and gp.y >= 0.0
			break
	rec("R-06", found and sc == 10, "score=%d hp=%d %s" % [sc, h, info])


# ---------------------------------------------------------------- R-05 被ダメージと無敵
func t_r05() -> void:
	await start()
	suppress()
	var hp_start := hp()
	var log: Array = []
	var hit_f := -1
	for i in 260:
		clear_bullets()
		if touching_count() == 0:
			spawn_at(player_pos() + Vector2(20, 0), 0.0)
		await process_frame
		log.append(hp())
		if hit_f < 0 and hp() < hp_start:
			hit_f = i
	var ok := false
	var note := "被弾なし"
	if hit_f >= 0 and hit_f + 66 < log.size():
		var a: int = log[hit_f]
		var b: int = log[hit_f + 54]
		var c: int = log[hit_f + 66]
		ok = hp_start == 5 and a == 4 and b == 4 and c == 3
		note = "初期HP=%d 被弾直後=%d 0.9秒後=%d 1.1秒後=%d (初被弾=%dフレーム目)" % [hp_start, a, b, c, hit_f]
	rec("R-05", ok, note)


# ---------------------------------------------------------------- R-07 ゲームオーバー
func t_r07() -> void:
	await start()
	suppress()
	set_score(70)
	set_hp(1)
	for k in 3:
		spawn_at(Vector2(1100.0, 100.0 + 120.0 * k), 120.0)
	var f0 := -1
	for i in 200:
		clear_bullets()
		if touching_count() == 0:
			spawn_at(player_pos() + Vector2(20, 0), 0.0)
		await process_frame
		if hp() <= 0:
			f0 = i
			break
	if f0 < 0:
		rec("R-07", false, "HP0にならなかった")
		return
	var reg := RegEx.new()
	reg.compile("\\bR\\b")
	var shown := -1
	var text := ""
	var snap1 := []
	for i in 31:
		await process_frame
		if i == 1:
			for e in enemies():
				snap1.append(epos(e))
		if shown < 0:
			for l in labels():
				var t: String = l.text
				if t.contains("70") and reg.search(t) != null:
					shown = i
					text = t.replace("\n", " / ")
	var snap2 := []
	for e in enemies():
		snap2.append(epos(e))
	var frozen := snap1.size() > 0 and snap1 == snap2
	var moved_note := "停止=%s(敵%d体)" % [frozen, snap1.size()]
	rec("R-07", shown >= 0 and frozen and over(), "表示=%sフレーム後 「%s」 %s" % [shown, text, moved_note], shown >= 0 and snap1.size() == 0)


# ---------------------------------------------------------------- R-08 リスタート
func state_reset() -> Array:
	return [score() == 0, hp() == 5, enemies().size() == 0, bullets().size() == 0, elapsed() < 0.2, not over()]


func t_r08() -> void:
	# (a) プレイ中
	await start()
	await fr(300)
	var pre := "事前: score=%d hp=%d 敵%d 弾%d t=%.1f" % [score(), hp(), enemies().size(), bullets().size(), elapsed()]
	await press_r()
	var st := state_reset()
	var p0 := player_pos()
	press(KEY_D, true)
	await fr(20)
	press(KEY_D, false)
	var op := player_pos().x - p0.x > 50.0 and not over()
	var ok_a: bool = not st.has(false) and op
	rec("R-08a(プレイ中)", ok_a, "%s / 事後(score0,hp5,敵0,弾0,t<0.2,非終了)=%s 操作可=%s" % [pre, st, op])
	# (b) ゲームオーバー中
	await start()
	suppress()
	set_hp(1)
	for i in 200:
		clear_bullets()
		if touching_count() == 0:
			spawn_at(player_pos() + Vector2(20, 0), 0.0)
		await process_frame
		if hp() <= 0:
			break
	var was_over := over()
	await fr(5)
	await press_r()
	var st2 := state_reset()
	var q0 := player_pos()
	press(KEY_D, true)
	await fr(20)
	press(KEY_D, false)
	var op2 := player_pos().x - q0.x > 50.0
	rec("R-08b(終了中)", was_over and not st2.has(false) and op2, "事前に終了=%s / 事後=%s 操作可=%s" % [was_over, st2, op2])


# ---------------------------------------------------------------- R-10 60秒の自動プレイ (エラーは実行ログで別途集計)
func t_r10() -> void:
	await start()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var keys := [KEY_W, KEY_A, KEY_S, KEY_D]
	var overs := 0
	var i := 0
	while i < 3600:
		if i % 20 == 0:
			for k in keys:
				press(k, rng.randf() < 0.4)
		if over():
			overs += 1
			await press_r()
			i += 5
			continue
		await process_frame
		i += 1
	for k in keys:
		press(k, false)
	rows.append(["R-10", "RUN-OK", "3600フレーム(60秒)完走。ゲームオーバー→R再開=%d回。ログのエラー数は別途集計" % overs])
