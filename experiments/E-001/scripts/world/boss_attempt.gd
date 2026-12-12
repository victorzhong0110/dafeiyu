extends RefCounted
## An attempt is disposable. The caller owns victory and exterior world state.
const MAX_HP := 10
var active := false
var hp := MAX_HP
var phase := 1
var clock := 0.0
var shield := true
var offline := false

func enter(outer_offline: bool, won: bool) -> bool:
	if active or won or not outer_offline:
		return false
	reset()
	active = true
	offline = outer_offline
	return true

func reset() -> void:
	active = false
	hp = MAX_HP
	phase = 1
	clock = 0
	shield = true
	offline = false

func tick(delta: float) -> bool:
	if not active:
		return false
	var period := 2.5 if phase == 1 else 1.8
	clock += delta
	var volley := clock >= period
	clock = fmod(clock, period)
	shield = clock < 0.65
	return volley

func damage(amount: int) -> bool:
	if not active or shield or amount <= 0:
		return false
	hp = maxi(0, hp - amount)
	phase = 2 if hp <= MAX_HP / 2 else 1
	if hp == 0:
		active = false
	return true
