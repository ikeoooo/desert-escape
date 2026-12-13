class_name Goal
extends Node
## 脱出の判定（T-40、T-41）。
## ① 砂漠の端: 中心から data/config.json の world.escape_distance 以上に着くと脱出。
## ② 地下基地の入口: scenes/world/base_entrance.tscn（BaseEntrance）で E を長押しすると脱出。


func _process(_delta: float) -> void:
	var p := Game.current.local_player if Game.current else null
	if p == null or p.state != Player.State.PLAYING:
		return
	var d := Vector2(p.global_position.x, p.global_position.z).length()
	if d >= Config.num("world.escape_distance"):
		p.escape("砂漠の端まで歩いた")
