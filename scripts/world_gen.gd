class_name Spawner
extends Node3D
## 物を乱数の種で砂漠に配置する（T-22）。scenes/game.tscn の Spawners の下に 1 種類 1 つ置く。
## 何を・いくつ・どの距離に置くかは、このノードのインスペクタで変える（コードは直さない）。
## 同じ種なら全員で同じ位置・同じ名前になる（名前で拾った物を全員の画面から消す）。

@export var item_scene: PackedScene
@export var count := 10
@export var min_distance := 60.0  ## 中心からの最小距離 (m)
@export var max_distance := 1900.0  ## 中心からの最大距離 (m)
@export var min_spacing := 40.0  ## 同じ種類どうしの最小間隔 (m)
@export var flatten_radius := 0.0  ## 0 より大きいと、地形をその半径でくぼませる（オアシス）
@export var y_offset := 0.0

var _positions: Array[Vector2] = []


## 位置だけ先に決める（地形より先。くぼみを作るため）
func choose_positions(seed_value: int) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [seed_value, name])
	_positions.clear()
	for i in count:
		for attempt in 40:
			var a := rng.randf() * TAU
			var t := rng.randf()
			var d := sqrt(lerpf(min_distance * min_distance, max_distance * max_distance, t))
			var p := Vector2(cos(a), sin(a)) * d
			var ok := true
			for q in _positions:
				if q.distance_to(p) < min_spacing:
					ok = false
					break
			if ok or attempt == 39:
				_positions.append(p)
				break
	return _positions


func flat_spots() -> Array:
	var out := []
	if flatten_radius > 0.0:
		for p in _positions:
			out.append(Vector3(p.x, p.y, flatten_radius))
	return out


## 決めた位置に置く（地形を作ったあと）
func place(seed_value: int, terrain: Terrain) -> void:
	clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:yaw" % [seed_value, name])
	for i in _positions.size():
		var p := _positions[i]
		var inst := item_scene.instantiate() as Node3D
		inst.name = "%s_%d" % [name, i]
		inst.position = Vector3(p.x, terrain.height_at(p.x, p.y) + y_offset, p.y)
		inst.rotation.y = rng.randf() * TAU
		add_child(inst)


func clear() -> void:
	for c in get_children():
		remove_child(c)
		c.free()
