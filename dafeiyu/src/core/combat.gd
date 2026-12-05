class_name Combat
extends RefCounted

static func damage_taken(armor: float, structure: bool, faction: String, packet: DamagePacket) -> float:
	var pierce := clampf(packet.armor_pierce, 0.0, 0.95)
	var remaining := clampf(armor, 0.0, 0.85) * (1.0 - pierce)
	var amount := packet.amount * (1.0 - remaining)
	if structure:
		amount *= 1.0 + maxf(packet.structure_bonus, 0.0)
	if faction == "grok":
		amount *= 1.0 + maxf(packet.grok_bonus, 0.0)
	return maxf(amount, 0.0)

static func strike(at: Vector2, hp: float, armor: float, structure: bool, faction: String, packet: DamagePacket, heat: HeatSink) -> float:
	var amount := damage_taken(armor, structure, faction, packet)
	if amount >= 0.5:
		Floater.spawn(at + Vector2(0, -18), _label(amount, packet.streak_mul), Color(1, 0.95, 0.75))
	if packet.inflict_overheat and heat != null and GameState.battlefield != null:
		heat.force_stall(GameState.battlefield.overheat_stall)
	return hp - amount

static func _label(amount: float, streak_mul: float) -> String:
	var shown := str(int(round(amount)))
	if streak_mul > 1.049:
		return "%s ×%.1f" % [shown, streak_mul]
	return shown
