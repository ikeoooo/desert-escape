class_name DayCycle
extends Node
## 1 日の時刻を進める（T-13）。実時間 data/config.json の day.day_length_sec（既定 1440 秒 = 24 分）で 1 日。
## 空の色・光の色は、scenes/world/sky.tscn の DayCycle のインスペクタ（グラデーション。左端 0 時 → 右端 24 時）で直す。
## 時刻はホストが決め、参加者へ 5 秒ごとに送る。

signal hour_changed(hour: float)

@export var sun: Sun
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var sky_top: Gradient  ## 空の上の色
@export var sky_horizon: Gradient  ## 地平線と霧の色
@export var ambient: Gradient  ## 環境光の色（明るさも色で決める）
@export var moon_energy := 0.18
@export var fog_density_day := 0.0032
@export var fog_density_night := 0.006

var hour := 7.0
var running := false
var _sync_timer := 0.0


func _ready() -> void:
	# インスペクタで未設定なら、子の同じ名前のノードを使う
	if sun == null:
		sun = get_node_or_null("Sun") as Sun
	if moon == null:
		moon = get_node_or_null("Moon") as DirectionalLight3D
	if world_environment == null:
		world_environment = get_node_or_null("WorldEnvironment") as WorldEnvironment
	hour = Config.num("day.start_hour")
	apply()


func _process(delta: float) -> void:
	if not running:
		return
	advance(delta)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and multiplayer.get_peers().size() > 0:
		_sync_timer += delta
		if _sync_timer >= 5.0:
			_sync_timer = 0.0
			_sync_hour.rpc(hour)


func advance(delta: float) -> void:
	hour = fmod(hour + delta * 24.0 / Config.num("day.day_length_sec"), 24.0)
	apply()


func set_hour(h: float) -> void:
	hour = fmod(h, 24.0)
	apply()


func temperature() -> float:
	return Temperature.at_hour(hour)


func apply() -> void:
	var t := hour / 24.0
	if sun:
		sun.apply_hour(hour)
	var sun_up := sin((hour - 6.0) / 12.0 * PI)
	if moon:
		moon.visible = sun_up < 0.05
		moon.light_energy = moon_energy * clampf(-sun_up * 4.0, 0.0, 1.0)
		moon.rotation = Vector3(-0.9, 2.4, 0.0)
	if world_environment and world_environment.environment:
		var env := world_environment.environment
		var top := sky_top.sample(t) if sky_top else Color(0.4, 0.6, 0.9)
		var hor := sky_horizon.sample(t) if sky_horizon else Color(0.8, 0.8, 0.8)
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
		if sky_mat:
			sky_mat.sky_top_color = top
			sky_mat.sky_horizon_color = hor
			sky_mat.ground_horizon_color = hor
			sky_mat.ground_bottom_color = hor.darkened(0.3)
		env.fog_light_color = hor
		env.fog_density = lerpf(fog_density_night, fog_density_day, clampf(sun_up * 3.0 + 0.5, 0.0, 1.0))
		if ambient:
			var a := ambient.sample(t)
			env.ambient_light_color = a
			env.ambient_light_energy = maxf(a.v, 0.05) * 1.2
	hour_changed.emit(hour)


@rpc("authority", "unreliable")
func _sync_hour(h: float) -> void:
	# ずれが小さいときは急に飛ばない
	if absf(h - hour) > 0.02:
		set_hour(h)
