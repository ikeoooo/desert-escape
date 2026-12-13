extends SceneTree
## 2 台の接続の確認用ボット（test/multi_check.sh から起動する）。引数 -- host / -- join
## ホスト: 接続を待ち、4 m/s で 4 秒歩く。自分の位置を記録。
## 参加者: ホストの姿を見る位置に立ち、見えたホストの位置を記録。そのあと水筒を拾う。
## 両方: マップの位置の合計（同じマップか）と、画面を 1 枚保存する。

var role := ""
var game: Node
var frame := 0
var t0 := -1
var shot_dir := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)  # テスト中は音を出さない
	for a in OS.get_cmdline_user_args():
		if a == "host" or a == "join":
			role = a
		elif a.begins_with("shots="):
			shot_dir = a.trim_prefix("shots=")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	game = main.get_node("Game")
	var net := root.get_node("Net")
	if role == "host":
		net.host.call_deferred("ホスト")
	else:
		net.join.call_deferred("127.0.0.1", "参加者")


func _key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)


func _log(kind: String, p: Vector3) -> void:
	print("MP|%s|%d|%s|%.3f|%.3f" % [role, Time.get_ticks_usec() / 1000 + int(Time.get_unix_time_from_system() * 0) , kind, p.x, p.z])


func _process(_delta: float) -> bool:
	frame += 1
	var me: Node3D = game.local_player
	if me == null:
		return false
	var others: Array = []
	for c in game.players.get_children():
		if c != me:
			others.append(c)
	if others.is_empty():
		if t0 >= 0 and Time.get_ticks_msec() - t0 > 12000:
			quit(0)  # 相手が先に終わったら、こちらも終わる
		return false
	if t0 < 0:
		t0 = Time.get_ticks_msec()
		var s := 0.0
		for sp in game.get_node("Spawners").get_children():
			for it in sp.get_children():
				s += it.global_position.x * 0.37 + it.global_position.z * 0.11
		print("MAP|%s|seed=%d|count=%d|sum=%.3f|players=%d" % [role, game.seed_value, game.get_node("Spawners/Cacti").get_child_count(), s, game.players.get_child_count()])
	var f := (Time.get_ticks_msec() - t0) / 1000.0  # 経過秒（2 台で描画の速さが違うので、フレームではなく時計で合わせる）
	var other: Node3D = others[0]
	var now := Time.get_ticks_msec() + _clock_offset()
	if role == "host":
		if _once("walk", f >= 1.0):
			me.rotation.y = 0.0
			_key(KEY_W, true)
		if _once("stop", f >= 5.0):
			_key(KEY_W, false)
		if f >= 0.5 and f <= 6.0:
			print("MP|host|%d|own|%.3f|%.3f" % [now, me.position.x, me.position.z])
		if _once("check", f >= 10.0):
			var b := game.get_node_or_null("Spawners/Bottles/Bottles_0")
			print("PICK|host|bottle_exists=%s|client_parasol_open=%s" % [b != null, other.parasol_open])
		if _once("quit", f >= 12.0):
			quit(0)
	else:
		if _once("place", f >= 0.3):
			me.position = other.position + Vector3(3.0, 0.0, -14.0)
			me.position.y = game.terrain.height_at(me.position.x, me.position.z)
		if f >= 0.3 and f <= 6.5:
			var to: Vector3 = other.global_position - me.global_position
			me.rotation.y = atan2(-to.x, -to.z)
		if f >= 0.5 and f <= 6.5:
			print("MP|join|%d|remote|%.3f|%.3f" % [now, other.position.x, other.position.z])
		if _once("goto", f >= 7.0):
			var b: Node3D = game.get_node("Spawners/Bottles/Bottles_0")
			me.position = b.global_position + Vector3(1.0, 0, 0)
			me.position.y = game.terrain.height_at(me.position.x, me.position.z)
		if _once("press", f >= 7.3):
			_key(KEY_E, true)
		if _once("release", f >= 7.6):
			_key(KEY_E, false)
		if _once("report", f >= 8.2):
			print("PICK|join|has_bottle=%s" % me.has_bottle)
			me.grant("parasol")
			me.parasol_open = true
		if _once("quit", f >= 11.0):
			quit(0)
	if _once("shot", f >= 3.0) and shot_dir != "":
		root.get_texture().get_image().save_png("%s/multi_%s.png" % [shot_dir, role])
	return false


var _done := {}


func _once(k: String, cond: bool) -> bool:
	if cond and not _done.has(k):
		_done[k] = true
		return true
	return false


## 2 つのプロセスで同じ時計を使う（起動からの時間ではなく、OS の時刻）
func _clock_offset() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) - Time.get_ticks_msec()
