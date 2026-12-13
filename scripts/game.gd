class_name Game
extends Node3D
## ゲームの進行（ラウンドの開始・拾う・サボテン・死亡・脱出・結果）。scenes/game.tscn の根。
## 決めるのはホスト（サーバー）。参加者はホストに頼み、ホストが全員に結果を送る。
## マップはホストが決めた乱数の種（seed）から全員が同じものを作る（T-22）。

signal round_started

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

static var current: Game

var seed_value := 0
var local_player: Player
var round_running := false
var round_time := 0.0
var _taken: Array = []  # 拾われた物のパス
var _used_cacti: Array = []
var _escapes := {}  # peer_id -> [方法, 秒]
var _deaths := {}  # peer_id -> 回数

@onready var terrain: Terrain = $World/Terrain
@onready var spawners: Node3D = $Spawners
@onready var players: Node3D = $Players
@onready var day: DayCycle = $Sky
@onready var rain: Rain = $Rain
@onready var hud: Hud = $HUD
@onready var result: ResultScreen = $Result
@onready var old_man: OldMan = $OldMan
@onready var start_point: Marker3D = $StartPoint
@onready var music: AudioStreamPlayer = $Music
@onready var wind: AudioStreamPlayer = $Wind


func _enter_tree() -> void:
	current = self


func _ready() -> void:
	hud.visible = false
	result.visible = false
	Net.session_started.connect(begin)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	result.restart_pressed.connect(restart_new_map)


## 接続できたら呼ばれる。ホスト（と 1 人）はマップを決めて始める。参加者はホストからの合図を待つ。
func begin() -> void:
	hud.visible = true
	music.play()
	wind.play()
	if multiplayer.is_server():
		_apply_round(randi(), [], [], Config.num("day.start_hour"), false)
		_spawn_player(multiplayer.get_unique_id())


func _on_peer_connected(id: int) -> void:
	if not multiplayer.is_server() or not round_running:
		return
	start_round.rpc_id(id, seed_value, _taken, _used_cacti, day.hour, rain.is_raining)
	_spawn_player(id)


func _on_peer_disconnected(id: int) -> void:
	if not multiplayer.is_server():
		return
	var p := players.get_node_or_null(str(id))
	if p:
		p.queue_free()
	_escapes.erase(id)
	_check_all_escaped.call_deferred()


func _spawn_player(id: int) -> void:
	if players.has_node(str(id)):
		return
	var p := PLAYER_SCENE.instantiate() as Player
	p.name = str(id)
	p.position = start_position(id)
	players.add_child(p, true)


func on_local_player(p: Player) -> void:
	local_player = p
	hud.bind(p)


func _process(delta: float) -> void:
	if round_running:
		round_time += delta


## スタート地点（人ごとに少しずらす）
func start_position(peer_id: int) -> Vector3:
	var a := float(absi(peer_id) % 7) / 7.0 * TAU
	var p := start_point.global_position + Vector3(cos(a), 0.0, sin(a)) * 2.5
	p.y = terrain.height_at(p.x, p.z)
	return p


@rpc("authority", "call_local", "reliable")
func start_round(new_seed: int, taken: Array, used: Array, hour: float, raining: bool) -> void:
	_apply_round(new_seed, taken, used, hour, raining)


func _apply_round(new_seed: int, taken: Array, used: Array, hour: float, raining: bool) -> void:
	seed_value = new_seed
	var flats := []
	for s in spawners.get_children():
		(s as Spawner).choose_positions(seed_value)
		flats.append_array((s as Spawner).flat_spots())
	terrain.build(seed_value, flats)
	for s in spawners.get_children():
		(s as Spawner).place(seed_value, terrain)
	_taken = taken.duplicate()
	_used_cacti = used.duplicate()
	for path in _taken:
		var n := get_node_or_null(path)
		if n:
			n.get_parent().remove_child(n)
			n.free()
	for path in _used_cacti:
		var c := get_node_or_null(path) as Cactus
		if c:
			c.mark_used()
	var om := start_point.global_position + Vector3(4.0, 0.0, -3.0)
	old_man.global_position = Vector3(om.x, terrain.height_at(om.x, om.z), om.z)
	_escapes.clear()
	_deaths.clear()
	round_time = 0.0
	round_running = true
	day.set_hour(hour)
	day.running = true
	rain.reset(raining)
	result.visible = false
	if local_player:
		local_player.reset_to_start()
	round_started.emit()


# --- 拾う（T-50） ---
func request_pickup(path: NodePath) -> void:
	_req_pickup.rpc_id(1, path)


@rpc("any_peer", "call_local", "reliable")
func _req_pickup(path: NodePath) -> void:
	if not multiplayer.is_server() or _taken.has(path):
		return
	var item := get_node_or_null(path) as Pickup
	if item == null:
		return
	_taken.append(path)
	_remove_item.rpc(path)
	_grant.rpc_id(_sender(), item.kind)


@rpc("authority", "call_local", "reliable")
func _remove_item(path: NodePath) -> void:
	var n := get_node_or_null(path)
	if n:
		n.queue_free()


@rpc("authority", "call_local", "reliable")
func _grant(kind: String) -> void:
	if local_player:
		local_player.grant(kind)


# --- サボテン（T-35） ---
func request_cactus(path: NodePath) -> void:
	_req_cactus.rpc_id(1, path)


@rpc("any_peer", "call_local", "reliable")
func _req_cactus(path: NodePath) -> void:
	if not multiplayer.is_server() or _used_cacti.has(path):
		return
	_used_cacti.append(path)
	_cactus_used.rpc(path)
	_cactus_result.rpc_id(_sender(), randf() < Config.num("cactus.chance"))


@rpc("authority", "call_local", "reliable")
func _cactus_used(path: NodePath) -> void:
	var c := get_node_or_null(path) as Cactus
	if c:
		c.mark_used()


@rpc("authority", "call_local", "reliable")
func _cactus_result(ok: bool) -> void:
	if local_player == null:
		return
	if ok:
		local_player.water.add_water(Config.num("cactus.recover"))
		local_player.play_local_sound("gulp")
		local_player.notify("サボテンから水が取れた！")
	else:
		local_player.notify("…中はカラカラだった")


# --- 死亡と煽り（T-42、T-43） ---
@rpc("any_peer", "call_local", "reliable")
func announce_death(peer_id: int, cause: String) -> void:
	hud.show_banner("%sが%sで死亡" % [Net.name_of(peer_id), cause], Config.num("death.message_sec"))
	if multiplayer.is_server():
		_deaths[peer_id] = int(_deaths.get(peer_id, 0)) + 1


@rpc("any_peer", "call_local", "reliable")
func old_man_taunt(peer_id: int, pick: int) -> void:
	var line := old_man.taunt(pick)
	if local_player and local_player.name.to_int() == peer_id:
		hud.show_subtitle("煽りじじい「%s」" % line, 5.0)


# --- 脱出と結果（T-40、T-41、T-44） ---
@rpc("any_peer", "call_local", "reliable")
func report_escape(method: String) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	_escapes[id] = [method, round_time]
	_announce_escape.rpc(id, method)
	_check_all_escaped()


@rpc("authority", "call_local", "reliable")
func _announce_escape(peer_id: int, method: String) -> void:
	hud.show_banner("%sが脱出した！（%s）" % [Net.name_of(peer_id), method], 3.0)


func _check_all_escaped() -> void:
	if not multiplayer.is_server() or not round_running:
		return
	var ids := [multiplayer.get_unique_id()]
	ids.append_array(multiplayer.get_peers())
	for id in ids:
		if not _escapes.has(id):
			return
	var rows := []
	for id in ids:
		rows.append([Net.name_of(id), _escapes[id][0], _escapes[id][1], int(_deaths.get(id, 0))])
	_show_results.rpc(rows)


@rpc("authority", "call_local", "reliable")
func _show_results(rows: Array) -> void:
	round_running = false
	result.show_rows(rows, multiplayer.is_server())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## 新しいマップで再開（ホストだけ）
func restart_new_map() -> void:
	if multiplayer.is_server():
		start_round.rpc(randi(), [], [], Config.num("day.start_hour"), false)


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()
