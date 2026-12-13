@tool
class_name Terrain
extends Node3D
## 起伏のある円形の砂漠（T-10）。乱数の種（seed）から高さを作り、区画ごとのメッシュにする。
## 形を変えるとき: scenes/world/desert.tscn の Terrain を選び、インスペクタの数値やノイズを直す。
## エディタでは「Editor Preview」をオンにすると、中心付近だけ作って見せる。
## ゲームは build(seed, flat_spots) を呼ぶ。高さは height_at(x, z) で取る（メッシュの面と一致する）。

@export var noise_large: FastNoiseLite  ## 大きなうねり
@export var noise_dunes: FastNoiseLite  ## 砂丘の尾根（Ridged）
@export var large_height := 16.0  ## 大きなうねりの高さ (m)
@export var dune_height := 7.0  ## 尾根の高さ (m)
@export var radius := 2000.0  ## 砂漠の半径 (m)。脱出の距離は data/config.json
@export var margin := 250.0  ## 端の外側にも作る幅 (m)
@export var cell := 8.0  ## 格子の間隔 (m)
@export var chunk_cells := 32  ## 1 区画の格子の数
@export var start_flat_radius := 25.0  ## スタート地点の平らな半径 (m)
@export var view_distance := 900.0  ## 区画を描く最大の距離 (m)
@export var material: Material
@export var editor_preview := false:
	set(v):
		editor_preview = v
		if Engine.is_editor_hint() and is_inside_tree():
			if v:
				build(0, [], 400.0)
			else:
				_clear()
@export var editor_preview_seed := 0

var built_seed := -1
var _n := 0  # 一辺の頂点数
var _origin := 0.0  # 格子の左上の座標
var _h := PackedFloat32Array()


func _ready() -> void:
	if Engine.is_editor_hint() and editor_preview:
		build(editor_preview_seed, [], 400.0)


## 地形を作る。flat_spots は [Vector3(x, z, 半径)]（オアシスのくぼみ）。build_radius は作る範囲（既定は全体）。
func build(seed_value: int, flat_spots: Array = [], build_radius: float = -1.0) -> void:
	_clear()
	built_seed = seed_value
	var r_all := radius + margin
	var r_build := r_all if build_radius <= 0.0 else minf(build_radius, r_all)
	_n = int(ceil(2.0 * r_all / cell)) + 1
	_origin = -r_all
	noise_large.seed = seed_value
	noise_dunes.seed = seed_value + 7919
	_h.resize(_n * _n)
	var flat_r2 := start_flat_radius * start_flat_radius
	var flat_r2_out := 9.0 * flat_r2
	for j in _n:
		var z := _origin + j * cell
		for i in _n:
			var x := _origin + i * cell
			var d2 := x * x + z * z
			if d2 > (r_build + cell * 2.0) * (r_build + cell * 2.0):
				_h[j * _n + i] = 0.0
				continue
			var h := noise_large.get_noise_2d(x, z) * large_height
			h += (noise_dunes.get_noise_2d(x, z) * 0.5 + 0.5) * dune_height
			if d2 < flat_r2_out:
				var t := clampf((sqrt(d2) - start_flat_radius) / (2.0 * start_flat_radius), 0.0, 1.0)
				h *= t * t * (3.0 - 2.0 * t)
			_h[j * _n + i] = h
	for s in flat_spots:
		_flatten(s.x, s.y, s.z)
	_build_meshes(r_build)


func _flatten(cx: float, cz: float, r: float) -> void:
	var center_h := height_at(cx, cz) - 1.2
	var i0 := maxi(0, int((cx - r * 1.6 - _origin) / cell))
	var i1 := mini(_n - 1, int((cx + r * 1.6 - _origin) / cell) + 1)
	var j0 := maxi(0, int((cz - r * 1.6 - _origin) / cell))
	var j1 := mini(_n - 1, int((cz + r * 1.6 - _origin) / cell) + 1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var x := _origin + i * cell
			var z := _origin + j * cell
			var d := Vector2(x - cx, z - cz).length()
			var w := 1.0 - clampf((d - r) / (r * 0.6), 0.0, 1.0)
			w = w * w * (3.0 - 2.0 * w)
			_h[j * _n + i] = lerpf(_h[j * _n + i], center_h, w)


func _hv(i: int, j: int) -> float:
	return _h[clampi(j, 0, _n - 1) * _n + clampi(i, 0, _n - 1)]


## (x, z) の地面の高さ。メッシュの三角形と同じ分け方で補間する。
func height_at(x: float, z: float) -> float:
	if _n == 0:
		return 0.0
	var gx := (x - _origin) / cell
	var gz := (z - _origin) / cell
	var i := clampi(int(floor(gx)), 0, _n - 2)
	var j := clampi(int(floor(gz)), 0, _n - 2)
	var fx := clampf(gx - i, 0.0, 1.0)
	var fz := clampf(gz - j, 0.0, 1.0)
	var h00 := _hv(i, j)
	var h10 := _hv(i + 1, j)
	var h01 := _hv(i, j + 1)
	var h11 := _hv(i + 1, j + 1)
	if fx >= fz:
		return h00 + (h10 - h00) * fx + (h11 - h10) * fz
	return h00 + (h11 - h01) * fx + (h01 - h00) * fz


## 範囲内の高さの最小と最大（採点用）
func height_range(r: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for j in _n:
		for i in _n:
			var x := _origin + i * cell
			var z := _origin + j * cell
			if x * x + z * z <= r * r:
				lo = minf(lo, _h[j * _n + i])
				hi = maxf(hi, _h[j * _n + i])
	return Vector2(lo, hi)


func _clear() -> void:
	for c in get_children():
		if c.name.begins_with("Chunk_"):
			remove_child(c)
			c.free()


func _build_meshes(r_build: float) -> void:
	var cells := _n - 1
	var chunks := int(ceil(float(cells) / chunk_cells))
	for cz in chunks:
		for cx in chunks:
			var i0 := cx * chunk_cells
			var j0 := cz * chunk_cells
			var i1 := mini(i0 + chunk_cells, cells)
			var j1 := mini(j0 + chunk_cells, cells)
			# 区画の中心に一番近い点が範囲外なら作らない
			var x0 := _origin + i0 * cell
			var x1 := _origin + i1 * cell
			var z0 := _origin + j0 * cell
			var z1 := _origin + j1 * cell
			var nx := clampf(0.0, x0, x1)
			var nz := clampf(0.0, z0, z1)
			if nx * nx + nz * nz > r_build * r_build:
				continue
			_build_chunk(i0, j0, i1, j1, "Chunk_%d_%d" % [cx, cz])


func _build_chunk(i0: int, j0: int, i1: int, j1: int, chunk_name: String) -> void:
	var w := i1 - i0 + 1
	var hgt := j1 - j0 + 1
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(w * hgt)
	normals.resize(w * hgt)
	uvs.resize(w * hgt)
	var k := 0
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var x := _origin + i * cell
			var z := _origin + j * cell
			verts[k] = Vector3(x, _h[j * _n + i], z)
			var dx := _hv(i + 1, j) - _hv(i - 1, j)
			var dz := _hv(i, j + 1) - _hv(i, j - 1)
			normals[k] = Vector3(-dx, 2.0 * cell, -dz).normalized()
			uvs[k] = Vector2(x, z) / 16.0
			k += 1
	var idx := PackedInt32Array()
	idx.resize((w - 1) * (hgt - 1) * 6)
	k = 0
	for j in hgt - 1:
		for i in w - 1:
			var a := j * w + i
			var b := a + 1
			var c := a + w
			var d := c + 1
			idx[k] = a
			idx[k + 1] = b
			idx[k + 2] = d
			idx[k + 3] = a
			idx[k + 4] = d
			idx[k + 5] = c
			k += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if material:
		mesh.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.name = chunk_name
	mi.mesh = mesh
	mi.visibility_range_end = view_distance
	add_child(mi)
