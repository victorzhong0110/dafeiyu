class_name WeaponConfig
extends Resource

@export var weapon_name: String = "蒸馏枪"
@export var base_fire_interval: float = 0.15
@export var base_damage: float = 10.0
@export var attacks: Array[AttackProfile] = []

func find_attack(id: int) -> AttackProfile:
	for attack in attacks:
		if attack != null and int(attack.id) == id:
			return attack
	if attacks.is_empty():
		return null
	return attacks[0]

func index_of(id: int) -> int:
	for i in attacks.size():
		if attacks[i] != null and int(attacks[i].id) == id:
			return i
	return 0
