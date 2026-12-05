extends Node

func persistent() -> StatBlock:
	var stats := StatBlock.new()
	if GameState.base_stats != null:
		stats = GameState.base_stats.clone()
	for inst in GameState.mounted_weights():
		if inst.definition != null:
			stats.accumulate(inst.definition.stat_delta)
	return stats.sanitized()

func resolved() -> StatBlock:
	return persistent()

func quant_profile(precision: float) -> Dictionary:
	var t := clampf((precision - 0.15) / 0.85, 0.0, 1.0)
	return {
		"damage_mul": lerpf(0.62, 1.32, t),
		"spread_mul": lerpf(1.9, 0.5, t),
		"energy_mul": lerpf(0.78, 1.22, t),
	}

func move_speed() -> float:
	var stats := resolved()
	var speed := 250.0 * stats.memory_bandwidth * GameState.cot.speed_mul
	if GameState.player_status != null and GameState.player_status.has(StatusEffectDef.Kind.COLD_START):
		speed *= 0.62
	return speed
