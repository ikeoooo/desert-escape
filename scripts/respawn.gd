class_name Respawn
extends Node
## 死亡と初期リス（T-42）。死因を全員の画面に data/config.json の death.message_sec 秒出し、
## そのあとスタート地点に戻す。戻ったとき、煽りじじいが煽る（T-43）。

@onready var player: Player = get_parent()


func on_died(cause: String) -> void:
	if not player.is_local() or player.state != Player.State.PLAYING:
		return
	player.state = Player.State.DEAD
	player.walking = false
	player.parasol_open = false
	Game.current.announce_death.rpc(player.name.to_int(), cause)
	await get_tree().create_timer(Config.num("death.message_sec")).timeout
	if not is_inside_tree() or player.state != Player.State.DEAD:
		return
	player.reset_to_start()
	Game.current.old_man_taunt.rpc(player.name.to_int(), randi())
