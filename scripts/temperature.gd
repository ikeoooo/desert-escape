class_name Temperature
extends RefCounted
## 時刻から気温を出す（T-14）。12 時が最高、0 時が最低。値は data/config.json の temperature。


static func at_hour(hour: float) -> float:
	var noon := Config.num("temperature.noon")
	var midnight := Config.num("temperature.midnight")
	var t := 0.5 + 0.5 * cos((hour - 12.0) / 24.0 * TAU)  # 12 時 = 1、0 時 = 0
	return lerpf(midnight, noon, t)


## 気温から 1 秒あたりの水分の減り（T-30）。最低気温で drain_at_midnight_temp、最高気温で drain_at_noon_temp。
static func water_drain(temp: float) -> float:
	var noon := Config.num("temperature.noon")
	var midnight := Config.num("temperature.midnight")
	var t := clampf((temp - midnight) / (noon - midnight), 0.0, 1.0)
	return lerpf(Config.num("water.drain_at_midnight_temp"), Config.num("water.drain_at_noon_temp"), t)
