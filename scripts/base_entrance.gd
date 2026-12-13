class_name BaseEntrance
extends Interactable
## 地下基地の入口（脱出方法②、T-41。要件の（仮）の案）。E を長押しすると脱出。秒数は data/config.json の base。


func interact(p: Player) -> void:
	p.escape("地下基地に入った")
