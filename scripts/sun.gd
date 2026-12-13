class_name Sun
extends DirectionalLight3D
## 本物のような太陽の動き（T-57）。6 時に東 (+X) から昇り、12 時に南寄りの高い所、18 時に西 (-X) に沈む。
## 色は sun_color（左端 0 時 → 右端 24 時）、高さの傾きは tilt_south で直す。

@export var sun_color: Gradient
@export var max_energy := 1.25
@export var tilt_south := 0.45  ## 南 (+Z) への傾き。0 で真上を通る

var direction_to_sun := Vector3.UP


func apply_hour(hour: float) -> void:
	var a := (hour - 6.0) / 12.0 * PI  # 6 時 = 0（東の地平線）、12 時 = PI/2、18 時 = PI（西）
	direction_to_sun = Vector3(cos(a), sin(a), tilt_south * sin(a) + 0.15).normalized()
	var up := Vector3.UP if absf(direction_to_sun.y) < 0.99 else Vector3.FORWARD
	basis = Basis.looking_at(-direction_to_sun, up)
	var elev := direction_to_sun.y
	light_energy = max_energy * clampf(elev * 4.0, 0.0, 1.0)
	visible = elev > -0.05
	shadow_enabled = elev > 0.02
	if sun_color:
		light_color = sun_color.sample(hour / 24.0)
