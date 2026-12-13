class_name Interactable
extends Node3D
## E で調べられる物の共通部分。オアシス・サボテン・落ちている物・地下基地の入口が継承する。
## 近づくと画面に prompt が出る。長押しの秒数は data/config.json のキーで決める（hold_key が空なら押した瞬間）。

@export var prompt := "調べる"
@export var hold_key := ""  ## 例: "oasis.hold_sec"
@export var reach := 0.0  ## 中心から縁までの距離 (m)。この縁から interact_range 以内で調べられる


func _ready() -> void:
	add_to_group("interactable")


func hold_time() -> float:
	return Config.num(hold_key) if hold_key != "" else 0.0


## 縁までの水平距離
func distance_to_player(p: Node3D) -> float:
	var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	return maxf(0.0, d - reach)


func can_interact(_p: Player) -> bool:
	return true


func interact(_p: Player) -> void:
	pass
