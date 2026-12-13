class_name Oasis
extends Interactable
## オアシス（T-33）。水辺で E を長押しすると水分が回復し、水筒を持っていれば満タンにする（T-51）。
## 回復量・長押しの秒数は data/config.json の oasis。見た目は scenes/world/oasis.tscn。


func interact(p: Player) -> void:
	p.water.add_water(Config.num("oasis.recover"))
	if p.has_bottle:
		p.bottle_water = Config.num("bottle.capacity")
	p.play_local_sound("drink")
	p.notify("水を飲んだ" + ("（水筒にもくんだ）" if p.has_bottle else ""))
