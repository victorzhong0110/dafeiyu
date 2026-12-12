extends RefCounted
const Status = preload("res://scripts/affixes/status_system.gd")
const CATALOG = preload("res://data/affixes.tres")
var statuses := Status.new(CATALOG.enemy_states)
var warning := -1.0
var locked_aim := Vector2.ZERO
var wait := 1.0

func tick(delta: float, origin: Vector2, player: Vector2, alive: bool, launch: Callable, warning_time: float) -> void:
	var effective := delta * statuses.factor("clock")
	statuses.tick(delta)
	if not alive or origin.distance_to(player) > 345:
		warning = -1
		wait = 0.75
		return
	if warning >= 0:
		warning -= effective
		if warning <= 0:
			warning = -1
			wait = 1.1
			launch.call(origin, origin.direction_to(locked_aim).rotated(statuses.aim_offset()))
	else:
		wait -= effective
		if wait <= 0:
			locked_aim = player
			warning = warning_time
