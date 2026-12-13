class_name Hud
extends CanvasLayer
## 画面の表示（T-32）。水分・気温・時刻を常に出す。調べる案内、長押しの進み、持ち物、お知らせ、死亡の表示、日傘の覆い。
## 文字の大きさ・位置・色は scenes/ui/hud.tscn で直す（ここは値を入れるだけ）。

var player: Player

var _banner_left := 0.0
var _sub_left := 0.0
var _notice_left := 0.0

@onready var water_label: Label = %WaterLabel
@onready var temp_label: Label = %TempLabel
@onready var time_label: Label = %TimeLabel
@onready var health_label: Label = %HealthLabel
@onready var prompt_label: Label = %PromptLabel
@onready var hold_bar: ProgressBar = %HoldBar
@onready var inventory_label: Label = %InventoryLabel
@onready var notice_label: Label = %NoticeLabel
@onready var banner_label: Label = %BannerLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var status_label: Label = %StatusLabel
@onready var parasol_cover: Control = %ParasolCover
@onready var rain_tint: ColorRect = %RainTint


func bind(p: Player) -> void:
	player = p
	p.notified.connect(show_notice)


func _process(delta: float) -> void:
	var g := Game.current
	if g == null:
		return
	var h := g.day.hour
	time_label.text = "時刻 %02d:%02d" % [int(h), int(fmod(h, 1.0) * 60.0)]
	temp_label.text = "気温 %d℃" % roundi(g.day.temperature())
	_tick_timers(delta)
	rain_tint.visible = g.rain.is_raining
	if player == null:
		return
	water_label.text = "水分 %d" % ceili(player.water.water)
	water_label.modulate = Color(1, 0.45, 0.4) if player.water.water < 25.0 else Color.WHITE
	health_label.visible = player.water.water <= 0.0
	health_label.text = "体力 %d（水がない！）" % ceili(player.water.health)
	parasol_cover.visible = player.parasol_open and player.state == Player.State.PLAYING
	var f := player.focus
	prompt_label.visible = f != null
	if f:
		prompt_label.text = "E: %s%s" % [f.prompt, "（長押し）" if f.hold_time() > 0.0 else ""]
	hold_bar.visible = f != null and f.hold_time() > 0.0 and player.hold_progress > 0.0
	if hold_bar.visible:
		hold_bar.value = player.hold_progress / f.hold_time() * 100.0
	var inv: PackedStringArray = []
	if player.has_bottle:
		inv.append("水筒 %d/%d [Q]" % [roundi(player.bottle_water), roundi(Config.num("bottle.capacity"))])
	if player.shoes_left > 0.0:
		inv.append("靴 のこり %d:%02d" % [int(player.shoes_left) / 60, int(player.shoes_left) % 60])
	if player.has_parasol:
		inv.append("日傘 [R] %s" % ("差している" if player.parasol_open else ""))
	inventory_label.text = "\n".join(inv)
	match player.state:
		Player.State.ESCAPED:
			status_label.text = "脱出した！（%s）\n仲間を待っています…" % player.escape_method
			status_label.visible = true
		Player.State.DEAD:
			status_label.text = "目の前が真っ暗になった…"
			status_label.visible = true
		_:
			status_label.visible = false


func show_notice(text: String) -> void:
	notice_label.text = text
	notice_label.visible = true
	_notice_left = 3.0


func show_banner(text: String, sec: float) -> void:
	banner_label.text = text
	banner_label.visible = true
	_banner_left = sec


func show_subtitle(text: String, sec: float) -> void:
	subtitle_label.text = text
	subtitle_label.visible = true
	_sub_left = sec


func _tick_timers(delta: float) -> void:
	if _banner_left > 0.0:
		_banner_left -= delta
		banner_label.visible = _banner_left > 0.0
	if _sub_left > 0.0:
		_sub_left -= delta
		subtitle_label.visible = _sub_left > 0.0
	if _notice_left > 0.0:
		_notice_left -= delta
		notice_label.visible = _notice_left > 0.0
