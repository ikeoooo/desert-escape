extends Node
## 接続の管理（自動で読み込まれる: Net）。ホスト・参加・1 人で開始（T-20）。
## ポートと最大人数は data/config.json の net。

signal session_started  ## ゲームを始めてよい（ホスト・1 人はすぐ、参加は接続できたとき）
signal session_failed(reason: String)
signal names_changed

var player_names: Dictionary = {}  # peer_id -> 表示名
var my_name := "おじさん"
var active := false


func host(display_name: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(int(Config.num("net.port")), int(Config.num("net.max_players")) - 1)
	if err != OK:
		session_failed.emit("ホストを開けない（ポート %d が使用中かも）" % int(Config.num("net.port")))
		return err
	multiplayer.multiplayer_peer = peer
	_begin(display_name)
	return OK


func join(address: String, display_name: String) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, int(Config.num("net.port")))
	if err != OK:
		session_failed.emit("接続できない: %s" % address)
		return err
	multiplayer.multiplayer_peer = peer
	my_name = display_name
	return OK


## 1 人で開始（開発・テスト用）
func start_solo(display_name: String) -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_begin(display_name)


func leave() -> void:
	active = false
	player_names.clear()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func name_of(peer_id: int) -> String:
	return str(player_names.get(peer_id, "おじさん%d" % peer_id))


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: session_failed.emit("接続に失敗した"))
	multiplayer.server_disconnected.connect(func() -> void:
		leave()
		session_failed.emit("ホストとの接続が切れた"))
	multiplayer.peer_disconnected.connect(func(id: int) -> void:
		player_names.erase(id)
		names_changed.emit())


func _begin(display_name: String) -> void:
	my_name = display_name
	player_names = {multiplayer.get_unique_id(): display_name}
	active = true
	session_started.emit()


func _on_connected() -> void:
	player_names[multiplayer.get_unique_id()] = my_name
	active = true
	_register_name.rpc_id(1, my_name)
	session_started.emit()


@rpc("any_peer", "reliable")
func _register_name(display_name: String) -> void:
	if not multiplayer.is_server():
		return
	player_names[multiplayer.get_remote_sender_id()] = display_name
	_set_names.rpc(player_names)
	names_changed.emit()


@rpc("authority", "reliable")
func _set_names(names: Dictionary) -> void:
	player_names = names
	names_changed.emit()
