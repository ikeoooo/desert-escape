class_name ResultScreen
extends CanvasLayer
## 結果画面（T-44）。全員が脱出すると出る。ホストは「新しいマップで再開」を押せる。見た目は scenes/ui/result.tscn。

signal restart_pressed

@onready var rows_label: Label = %RowsLabel
@onready var restart_button: Button = %RestartButton
@onready var wait_label: Label = %WaitLabel


func _ready() -> void:
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())


## rows: [[名前, 脱出方法, 秒, 死んだ回数], ...]
func show_rows(rows: Array, is_host: bool) -> void:
	var lines: PackedStringArray = []
	for r in rows:
		var sec := int(r[2])
		lines.append("%s　%s　%d分%02d秒　死亡 %d 回" % [r[0], r[1], sec / 60, sec % 60, int(r[3])])
	rows_label.text = "\n".join(lines)
	restart_button.visible = is_host
	wait_label.visible = not is_host
	visible = true
