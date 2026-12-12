extends RefCounted
const Stats = preload("res://scripts/stats/vector.gd")
const CATALOG = preload("res://data/affixes.tres")
signal launched(origin: Vector2, direction: Vector2, spec: Dictionary)
signal overloaded
var cooldown := 0.0
var load_units := 0.0

func tick(delta: float) -> void:
	cooldown = maxf(0, cooldown - delta)
	load_units = maxf(0, load_units - 3.2 * delta)

func fire(origin: Vector2, direction: Vector2, id: String, stats: Dictionary, scatter_factor: float = 1.0) -> bool:
	if cooldown > 0.00001 or direction.is_zero_approx() or not CATALOG.attacks.has(id):
		return false
	var spec: Dictionary = CATALOG.attacks[id].duplicate()
	spec["attack"] = id
	spec["power"] = Stats.power(stats)
	spec["range"] = Stats.RULES.shot_range
	var spread := Stats.dispersion(stats) * scatter_factor
	cooldown = Stats.interval(stats)
	for angle in spec.get("angles", [0.0]):
		var facing := direction.normalized().rotated(float(angle) + randf_range(-spread, spread))
		launched.emit(origin + facing * 15.0, facing, spec)
	load_units += 1.0
	if load_units >= 6.0 + 0.35 * stats["上下文容量"]:
		load_units = 0.0
		overloaded.emit()
	return true
