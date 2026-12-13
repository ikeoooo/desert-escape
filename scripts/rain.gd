class_name Rain
extends Node3D
## たまに降る雨（T-34）。降っている間は水分が増える（water.gd）。いつ降るかはホストが決めて全員に送る。
## 間隔と長さは data/config.json の rain。雨粒・跳ね・音は scenes/world/rain.tscn。

var is_raining := false
var _timer := 0.0
var _rng := RandomNumberGenerator.new()

@onready var drops: GPUParticles3D = $Drops
@onready var splashes: GPUParticles3D = $Splashes
@onready var sound: AudioStreamPlayer = $Sound


func _ready() -> void:
	_rng.randomize()
	_apply(false)


func reset(raining: bool) -> void:
	_timer = _rng.randf_range(Config.num("rain.interval_min_sec"), Config.num("rain.interval_max_sec"))
	_apply(raining)


func _process(delta: float) -> void:
	var p := Game.current.local_player if Game.current else null
	if p:
		global_position = p.global_position
	if not (multiplayer.has_multiplayer_peer() and multiplayer.is_server()) or not Game.current.round_running:
		return
	_timer -= delta
	if _timer <= 0.0:
		if is_raining:
			_timer = _rng.randf_range(Config.num("rain.interval_min_sec"), Config.num("rain.interval_max_sec"))
		else:
			_timer = _rng.randf_range(Config.num("rain.duration_min_sec"), Config.num("rain.duration_max_sec"))
		set_raining.rpc(not is_raining)


@rpc("authority", "call_local", "reliable")
func set_raining(on: bool) -> void:
	_apply(on)
	var p := Game.current.local_player if Game.current else null
	if p:
		p.notify("雨だ！ 上を向いて水を飲もう" if on else "雨がやんだ")


func _apply(on: bool) -> void:
	is_raining = on
	drops.emitting = on
	splashes.emitting = on
	if on and not sound.playing:
		sound.play()
	elif not on:
		sound.stop()
