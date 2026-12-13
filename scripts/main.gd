extends Node
## 起動の入口。scenes/main.tscn = ロビー（Lobby）とゲーム（Game）。
## コマンドラインで自動開始できる（確認・テスト用。`godot -- --solo` / `-- --host` / `-- --join=127.0.0.1` / `--name=いけお`）。


func _ready() -> void:
	Net.session_failed.connect(_on_failed)
	var display_name := "おじさん"
	var mode := ""
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a == "--solo" or a == "--host":
			mode = a
		elif a.begins_with("--join="):
			mode = "--join"
			address = a.trim_prefix("--join=")
		elif a.begins_with("--name="):
			display_name = a.trim_prefix("--name=")
	match mode:
		"--solo":
			Net.start_solo.call_deferred(display_name)
		"--host":
			Net.host.call_deferred(display_name)
		"--join":
			Net.join.call_deferred(address, display_name)


func _on_failed(_reason: String) -> void:
	# 途中で切れたら、ゲームを片付けてロビーに戻す
	if Game.current and Game.current.round_running:
		Net.leave()
		get_tree().reload_current_scene()
