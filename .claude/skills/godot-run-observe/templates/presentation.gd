extends SceneTree
## 汎用の撮影ボット。メインシーンを起動し、キーをランダムに押して動きを出す。
## 使い方: observe.sh <proj> --script <このファイル>
## ゲームに合わせて KEYS と操作を書き換える (例: 射撃ボタン、ゲームオーバー時の R 再開)。
## 撮影は「動きが最後まで進む」ことが条件。静止した時間や1コマの繰り返しは不可。

const KEYS: Array[int] = [KEY_W, KEY_A, KEY_S, KEY_D]
const CHANGE_EVERY := 20   # フレームごとに押し直す
const HOLD_RATE := 0.45    # 各キーを押している確率

var rng := RandomNumberGenerator.new()
var frame := 0


func _initialize() -> void:
	rng.seed = 1  # 毎回同じ動きにする
	var packed: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var game: Node = packed.instantiate()
	root.add_child(game)
	current_scene = game


func _process(_delta: float) -> bool:
	frame += 1
	if frame % CHANGE_EVERY == 1:
		for k in KEYS:
			_press(k, rng.randf() < HOLD_RATE)
	return false  # 終了は --quit-after に任せる


func _press(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = down
	Input.parse_input_event(ev)
