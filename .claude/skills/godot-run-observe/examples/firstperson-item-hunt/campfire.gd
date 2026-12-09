extends Node3D
## 焚火 (campfire.tscn)。**炎は Godot のパーティクル (GPUParticles3D) で作る立体の粒** (低ポリの炎の舌が、根元から上り、先が細くなって消える)。
## 暖かい光 (OmniLight3D) をゆっくりゆらがせ、炎の量も一緒に息づく。火の粉・煙も GPUParticles3D、地面の光は fire_glow.gdshader。
## チルな雰囲気: 動きはゆっくり、光はやわらかく。

## 光の強さ・炎の量の今の値 (テスト用)
var light_energy_now: float = 0.0
var flame_amount_now: float = 1.0
## 炎の粒の発生源 (外側の炎・芯の炎)
var flame_systems: Array[GPUParticles3D] = []

@onready var _flame: GPUParticles3D = $Flame
@onready var _core: GPUParticles3D = $FlameCore
@onready var _light: OmniLight3D = $Light
@onready var _embers: GPUParticles3D = $Embers
@onready var _smoke: GPUParticles3D = $Smoke
@onready var _glow: MeshInstance3D = $Glow

var _base_energy: float = 1.6
var _hz: float = 0.9
var _depth: float = 0.22
var _flame_depth: float = 0.18
var _glow_intensity: float = 0.65
var _t: float = 0.0
var _enabled: bool = true


func _ready() -> void:
	flame_systems = [_flame, _core]


## cfg: data/config.json の campfire 欄
func setup(cfg: Dictionary) -> void:
	_base_energy = float(cfg["light_energy"])
	_hz = float(cfg["flicker_hz"])
	_depth = float(cfg["flicker_depth"])
	_flame_depth = float(cfg["flame_depth"])
	_glow_intensity = float(cfg["glow_intensity"])
	_light.light_color = Color.html(String(cfg["light_color"]))
	_light.light_energy = _base_energy
	(_glow.material_override as ShaderMaterial).set_shader_parameter("intensity", _glow_intensity)


## 火を付ける・消す (テスト・比較用)
func set_fire(on: bool) -> void:
	_enabled = on
	for ps in [_flame, _core, _embers, _smoke]:
		ps.emitting = on
		ps.visible = on   # 飛んでいる粒もすぐ消える
	_light.visible = on
	_glow.visible = on


func _process(delta: float) -> void:
	_t += delta
	if not _enabled:
		return
	# 光: ゆっくりした 2 つの波を重ねて、自然なゆらぎ (最大 _depth だけ弱くなる)
	var w := 0.5 + 0.5 * (0.6 * sin(TAU * _hz * _t) + 0.4 * sin(TAU * _hz * 2.3 * _t + 1.3))
	light_energy_now = _base_energy * (1.0 - _depth * w)
	_light.light_energy = light_energy_now
	(_glow.material_override as ShaderMaterial).set_shader_parameter("flicker", 1.0 - _depth * w * 0.6)
	# 炎の量: 光と同じ波で、粒の出る割合をゆらす (明るいとき炎が大きく、暗いとき小さい)
	flame_amount_now = 1.0 - _flame_depth * w
	for ps in flame_systems:
		ps.amount_ratio = flame_amount_now
