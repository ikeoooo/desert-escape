class_name Player
extends Node3D
## おじさん（T-11、T-12）。WASD で歩き、歩くと視点が揺れて砂の足音が鳴る。マウスで見回す。
## 見た目・カメラ・音の配置は scenes/player/player.tscn、数値は data/config.json の player。
## ノード名 = 接続 ID。その ID の人だけが操作し、位置などは MultiplayerSynchronizer で全員に送る（T-21）。

enum State { PLAYING, DEAD, ESCAPED }

signal notified(text: String)

const LOCAL_ONLY_LAYER := 2  # 自分の体は自分のカメラに映さない

@export var walking := false
@export var parasol_open := false
@export var state := State.PLAYING

var has_bottle := false
var bottle_water := 0.0
var shoes_left := 0.0  # 靴の残り（歩いた秒数）。0 なら履いていない
var has_parasol := false
var escape_method := ""

var bob_offset := 0.0
var step_count := 0
var focus: Interactable
var hold_progress := 0.0

var _bob_phase := 0.0
var _hold_locked := false
var _hold_target: Interactable
var _anim: AnimationPlayer
var _cur_anim := ""
var _sounds := {
	"drink": preload("res://assets/audio/drink_loop.ogg"),
	"gulp": preload("res://assets/audio/gulp.ogg"),
	"pickup": preload("res://assets/audio/pickup.ogg"),
	"fill": preload("res://assets/audio/fill_bottle.ogg"),
}

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var model: Node3D = $Model
@onready var footsteps: AudioStreamPlayer3D = $Footsteps
@onready var whistle: Whistle = $Whistle
@onready var water: Water = $Water
@onready var respawn: Respawn = $Respawn
@onready var dust: GPUParticles3D = $Dust
@onready var parasol_model: Node3D = $ParasolHeld
@onready var name_label: Label3D = $NameLabel
@onready var local_sfx: AudioStreamPlayer = $LocalSfx


func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())


func is_local() -> bool:
	return is_multiplayer_authority()


func _ready() -> void:
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		for n in ["CharacterArmature|Walk", "CharacterArmature|Idle"]:
			if _anim.has_animation(n):
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	name_label.text = Net.name_of(name.to_int())
	head.position.y = Config.num("player.eye_height")
	if is_local():
		camera.current = true
		camera.cull_mask &= ~(1 << (LOCAL_ONLY_LAYER - 1))
		for vi in model.find_children("*", "VisualInstance3D", true, false):
			(vi as VisualInstance3D).layers = 1 << (LOCAL_ONLY_LAYER - 1)
		for vi in parasol_model.find_children("*", "VisualInstance3D", true, false):
			(vi as VisualInstance3D).layers = 1 << (LOCAL_ONLY_LAYER - 1)
		name_label.visible = false
		Game.current.on_local_player(self)
	else:
		camera.current = false
	water.died.connect(respawn.on_died)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := Config.num("player.mouse_sensitivity")
		rotate_y(-event.relative.x * sens)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * sens, -1.4, 1.4)
	elif event is InputEventMouseButton and event.pressed and not Game.current.result.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif state == State.PLAYING:
		if event.is_action_pressed("whistle"):
			whistle.try_blow()
		elif event.is_action_pressed("drink_bottle"):
			drink_from_bottle()
		elif event.is_action_pressed("toggle_parasol") and has_parasol:
			parasol_open = not parasol_open


func _physics_process(delta: float) -> void:
	if is_local():
		_local_update(delta)
	_update_bob(delta)
	_update_visuals()


func _local_update(delta: float) -> void:
	var terrain := Game.current.terrain
	var input := Vector2.ZERO
	if state == State.PLAYING:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := transform.basis * Vector3(input.x, 0.0, input.y)
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	position += dir * current_speed() * delta
	position.y = terrain.height_at(position.x, position.z)
	walking = dir.length() > 0.1
	if walking and shoes_left > 0.0:
		shoes_left -= delta
		if shoes_left <= 0.0:
			shoes_left = 0.0
			notify("靴が壊れた…")
	if state == State.PLAYING:
		water.raining = Game.current.rain.is_raining
		water.drain_multiplier = Config.num("parasol.drain_multiplier") if parasol_open else 1.0
		water.tick(delta, Game.current.day.temperature())
	_update_interaction(delta)


func current_speed() -> float:
	var s := Config.num("player.walk_speed")
	if shoes_left > 0.0:
		s *= Config.num("shoes.speed_multiplier")
	return s


## 視点の揺れと足音（T-12）。1 歩 = 揺れの半周期。他の人の画面でも同じ計算で足音を鳴らす。
func _update_bob(delta: float) -> void:
	if walking and state == State.PLAYING:
		var rate := Config.num("player.steps_per_second") * current_speed() / Config.num("player.walk_speed")
		var before := floori(_bob_phase / PI)
		_bob_phase += delta * PI * rate
		if floori(_bob_phase / PI) > before:
			_step()
		bob_offset = -Config.num("player.bob_amplitude") * absf(sin(_bob_phase))
	else:
		_bob_phase = 0.0
		bob_offset = lerpf(bob_offset, 0.0, 1.0 - exp(-Config.num("player.bob_return_speed") * delta))
	camera.position.y = bob_offset
	camera.rotation.z = sin(_bob_phase) * 0.004 if walking else lerpf(camera.rotation.z, 0.0, 0.2)


func _step() -> void:
	step_count += 1
	footsteps.play()


func _update_visuals() -> void:
	model.visible = state != State.ESCAPED
	parasol_model.visible = parasol_open and state == State.PLAYING
	dust.emitting = walking and state == State.PLAYING
	if _anim:
		var want := "CharacterArmature|Idle"
		if state == State.DEAD:
			want = "CharacterArmature|Death"
		elif walking:
			want = "CharacterArmature|Walk"
		if want != _cur_anim and _anim.has_animation(want):
			_cur_anim = want
			_anim.play(want, 0.2)


## E で調べる。近くで一番近い物に、長押しの秒数だけ押し続けると実行。途中で離すと中断（T-30）。
func _update_interaction(delta: float) -> void:
	focus = _find_focus() if state == State.PLAYING else null
	var pressed := Input.is_action_pressed("interact")
	if not pressed:
		_hold_locked = false
	if focus and pressed and not _hold_locked:
		if _hold_target != focus:
			_hold_target = focus
			hold_progress = 0.0
		hold_progress += delta
		if hold_progress >= focus.hold_time():
			focus.interact(self)
			hold_progress = 0.0
			_hold_locked = true
	else:
		hold_progress = 0.0
		_hold_target = null


func _find_focus() -> Interactable:
	var best: Interactable = null
	var best_d := Config.num("player.interact_range")
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.is_inside_tree():
			continue
		var d := it.distance_to_player(self)
		if d <= best_d and it.can_interact(self):
			best = it
			best_d = d
	return best


func drink_from_bottle() -> void:
	if not has_bottle:
		return
	if bottle_water <= 0.0:
		notify("水筒は空っぽだ。オアシスでくもう")
		return
	var sip := minf(Config.num("bottle.sip"), bottle_water)
	bottle_water -= sip
	water.add_water(sip)
	play_local_sound("gulp")
	notify("水筒の水を飲んだ")


func can_take(kind: String) -> bool:
	match kind:
		"bottle":
			return not has_bottle
		"parasol":
			return not has_parasol
	return true


func grant(kind: String) -> void:
	match kind:
		"bottle":
			has_bottle = true
			bottle_water = 0.0
			notify("水筒を拾った（オアシスでくめる。Q で飲む）")
		"shoes":
			shoes_left = Config.num("shoes.durability_walk_sec")
			notify("靴を履いた。速く歩ける！")
		"parasol":
			has_parasol = true
			notify("日傘を拾った（R で差す）")
	play_local_sound("pickup")


func escape(method: String) -> void:
	if state != State.PLAYING:
		return
	state = State.ESCAPED
	escape_method = method
	walking = false
	parasol_open = false
	Game.current.report_escape.rpc_id(1, method)


## スタート地点に戻し、本人の持ち物と水分を初期状態にする（R-52 の（仮）の案）
func reset_to_start() -> void:
	position = Game.current.start_position(name.to_int())
	water.reset()
	has_bottle = false
	bottle_water = 0.0
	shoes_left = 0.0
	has_parasol = false
	parasol_open = false
	escape_method = ""
	state = State.PLAYING


func notify(text: String) -> void:
	notified.emit(text)


func play_local_sound(kind: String) -> void:
	if _sounds.has(kind):
		local_sfx.stream = _sounds[kind]
		local_sfx.play()
