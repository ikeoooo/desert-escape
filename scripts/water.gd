class_name Water
extends Node
## 水分メーター（T-30）と、水が足りないときの処理（T-31）。プレイヤーの子に置く。
## 水分は時間で減り、気温が高いほど早く減る。雨の間は減らずに増える。水分 0 の間は体力が減り、0 で死亡。
## 数値は data/config.json の water・rain・parasol。

signal died(cause: String)

var water := 100.0
var health := 100.0
var drain_multiplier := 1.0  # 日傘で 0.5
var raining := false
var dead := false


func _ready() -> void:
	reset()


func reset() -> void:
	water = Config.num("water.start")
	health = Config.num("water.health_max")
	dead = false


func max_water() -> float:
	return Config.num("water.max")


func add_water(amount: float) -> void:
	water = clampf(water + amount, 0.0, max_water())


## 1 秒あたりの変化（減るときは負）
func rate(temp: float) -> float:
	if raining:
		return Config.num("rain.recover_per_sec")
	return -Temperature.water_drain(temp) * drain_multiplier


func tick(delta: float, temp: float) -> void:
	if dead:
		return
	water = clampf(water + rate(temp) * delta, 0.0, max_water())
	if water <= 0.0:
		health -= Config.num("water.health_loss_per_sec") * delta
		if health <= 0.0:
			health = 0.0
			dead = true
			died.emit("脱水")
	else:
		health = minf(Config.num("water.health_max"), health + Config.num("water.health_regen_per_sec") * delta)
