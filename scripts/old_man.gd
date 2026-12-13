class_name OldMan
extends Node3D
## スタート地点の煽りじじい（T-43）。戻ってきた人を煽る。煽りの言葉は data/config.json の old_man.taunts。

@export var speech_sec := 6.0
## モデルの腕（両腕で 1 つの部品）を、中心を保ったまま横に縮める。素材を替えたら arms_parts を空にする
@export var arms_parts: PackedStringArray = ["Cube_002", "Cube_003"]
@export var arms_width_scale := 0.34

var last_line := ""
var taunt_count := 0
var _left := 0.0

@onready var speech: Label3D = $Speech


func _ready() -> void:
	speech.visible = false
	_fold_arms()


func _fold_arms() -> void:
	for part in arms_parts:
		var arms := find_child(part, true, false) as MeshInstance3D
		if arms:
			_squeeze(arms)


func _squeeze(arms: MeshInstance3D) -> void:
	# 部品は回転して入っていることがあるので、親から見て横 (x) に一番近い軸を縮める
	var t := arms.transform
	var axis := 0
	for i in 3:
		if absf(t.basis[i].normalized().x) > absf(t.basis[axis].normalized().x):
			axis = i
	var k := Vector3.ONE
	k[axis] = arms_width_scale
	var c := arms.get_aabb().get_center()
	var pivot := t * c
	t.basis = t.basis * Basis.from_scale(k)
	t.origin += pivot - t * c
	arms.transform = t


func taunt(pick: int) -> String:
	var lines: Array = Config.value("old_man.taunts", ["……"])
	last_line = str(lines[absi(pick) % lines.size()])
	taunt_count += 1
	speech.text = last_line
	speech.visible = true
	_left = speech_sec
	return last_line


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			speech.visible = false
	# 自分の方を向く
	var p := Game.current.local_player if Game.current else null
	if p:
		var to := p.global_position - global_position
		to.y = 0.0
		if to.length() > 0.5:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 0.05)
