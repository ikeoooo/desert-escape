class_name Pickup
extends Interactable
## 落ちている物（T-50）。E で拾うと持ち物になり、全員の画面から消える。
## kind: "bottle"（水筒）/ "shoes"（靴）/ "parasol"（日傘）。見た目は scenes/items/<名前>.tscn。

@export_enum("bottle", "shoes", "parasol") var kind := "bottle"

var _t := 0.0


func can_interact(p: Player) -> bool:
	return p.can_take(kind)


func interact(_p: Player) -> void:
	Game.current.request_pickup(Game.current.get_path_to(self))


func _process(delta: float) -> void:
	# ゆっくり回って、拾える物だと分かるようにする
	_t += delta
	var m := get_node_or_null("Model") as Node3D
	if m:
		m.rotation.y = _t * 0.8
		m.position.y = 0.25 + sin(_t * 2.0) * 0.08
