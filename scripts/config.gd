extends Node
## ルールの数値を data/config.json から読む（自動で読み込まれる: Config）。
## 数値を変えるときはコードではなく data/config.json を直す。
## 使い方: Config.num("water.drain_at_noon_temp")

const PATH := "res://data/config.json"

var data: Dictionary = {}


func _ready() -> void:
	load_file()


func load_file() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		push_error("config.json を開けない: %s" % PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("config.json の形が正しくない")


## "区分.名前" で値を取る。無いときは fallback。
func value(path: String, fallback: Variant = null) -> Variant:
	if data.is_empty():
		load_file()
	var cur: Variant = data
	for part in path.split("."):
		if cur is Dictionary and (cur as Dictionary).has(part):
			cur = (cur as Dictionary)[part]
		else:
			push_error("config.json に無い: %s" % path)
			return fallback
	return cur


func num(path: String) -> float:
	return float(value(path, 0.0))
