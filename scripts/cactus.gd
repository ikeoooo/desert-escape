class_name Cactus
extends Interactable
## サボテン（T-35）。E で調べると、確率で水分が回復する。同じサボテンは 1 回だけ（全員で共通）。
## 確率・回復量は data/config.json の cactus。見た目は scenes/items/cactus.tscn。

var used := false


func can_interact(_p: Player) -> bool:
	return not used


func interact(_p: Player) -> void:
	Game.current.request_cactus(Game.current.get_path_to(self))


func mark_used() -> void:
	used = true
	prompt = "（もう調べた）"
	var m := get_node_or_null("Model") as Node3D
	if m:
		m.scale = Vector3(m.scale.x, m.scale.y * 0.85, m.scale.z)
