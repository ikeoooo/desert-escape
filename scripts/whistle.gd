class_name Whistle
extends AudioStreamPlayer3D
## 口笛（T-24）。V で吹くと全員の画面で、その人の位置から 3D の音で鳴る（方向が分かる）。
## 聞こえる距離・連続で吹けない秒数は data/config.json の whistle。

var blow_count := 0
var _cool := 0.0


func _ready() -> void:
	max_distance = Config.num("whistle.max_distance")


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)


func try_blow() -> bool:
	if _cool > 0.0:
		return false
	_cool = Config.num("whistle.cooldown_sec")
	blow.rpc()
	return true


@rpc("authority", "call_local", "reliable")
func blow() -> void:
	blow_count += 1
	play()
