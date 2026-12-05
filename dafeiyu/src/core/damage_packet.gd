class_name DamagePacket
extends RefCounted

var amount: float = 0.0
var attack_id: int = -1
var armor_pierce: float = 0.0
var structure_bonus: float = 0.0
var grok_bonus: float = 0.0
var streak_step: float = 0.0
var streak_cap: float = 1.0
var streak_mul: float = 1.0
var inflict_overheat: bool = false
var from_player: bool = false

func cloned() -> DamagePacket:
	var copy := DamagePacket.new()
	copy.amount = amount
	copy.attack_id = attack_id
	copy.armor_pierce = armor_pierce
	copy.structure_bonus = structure_bonus
	copy.grok_bonus = grok_bonus
	copy.streak_step = streak_step
	copy.streak_cap = streak_cap
	copy.streak_mul = streak_mul
	copy.inflict_overheat = inflict_overheat
	copy.from_player = from_player
	return copy
