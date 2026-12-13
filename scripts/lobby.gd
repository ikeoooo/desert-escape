class_name Lobby
extends CanvasLayer
## ホストと参加の画面（T-20）。名前と接続先を入れ、「ホストになる」「参加する」「1 人で遊ぶ」を選ぶ。
## 見た目は scenes/ui/lobby.tscn。

@onready var name_edit: LineEdit = %NameEdit
@onready var address_edit: LineEdit = %AddressEdit
@onready var host_button: Button = %HostButton
@onready var join_button: Button = %JoinButton
@onready var solo_button: Button = %SoloButton
@onready var status_label: Label = %StatusLabel
@onready var click: AudioStreamPlayer = $Click


func _ready() -> void:
	host_button.pressed.connect(func() -> void:
		click.play()
		Net.host(_name()))
	join_button.pressed.connect(func() -> void:
		click.play()
		status_label.text = "%s に接続中…" % address_edit.text
		Net.join(address_edit.text.strip_edges(), _name()))
	solo_button.pressed.connect(func() -> void:
		click.play()
		Net.start_solo(_name()))
	Net.session_started.connect(func() -> void: visible = false)
	Net.session_failed.connect(func(reason: String) -> void:
		visible = true
		status_label.text = reason)


func _name() -> String:
	var n := name_edit.text.strip_edges()
	return n if n != "" else "おじさん"
