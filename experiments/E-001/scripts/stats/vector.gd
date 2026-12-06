extends RefCounted
const CATALOG = preload("res://data/affixes.tres")
const RULES = preload("res://data/m1.tres")

static func blank() -> Dictionary:
	var v := {}
	for key in CATALOG.attributes:
		v[key] = 0.0
	return v

static func valid(v: Dictionary) -> bool:
	if v.size() != CATALOG.attributes.size():
		return false
	for key in CATALOG.attributes:
		var value = v.get(key)
		if typeof(value) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(float(value)) or value < 0:
			return false
	return true

static func total(v: Dictionary) -> float:
	var result := 0.0
	for value in v.values():
		result += float(value)
	return result

static func movement(v: Dictionary) -> float:
	var strain := maxf(0, v["参数规模"] - v["显存带宽"])
	return (RULES.base_speed + 3.0 * v["显存带宽"]) / (1.0 + 0.012 * strain)

static func max_hp(v: Dictionary) -> int:
	return RULES.player_health + floori(2.0 * v["上下文容量"])

static func bag_capacity(v: Dictionary) -> int:
	return RULES.bag_capacity + floori(v["上下文容量"] / 5.0)

static func interval(v: Dictionary) -> float:
	return maxf(0.07, RULES.base_cooldown / (1.0 + v["算力吞吐"] * 0.06))

static func power(v: Dictionary) -> int:
	return 1 + floori(v["参数规模"] / 3.0)

static func dispersion(v: Dictionary) -> float:
	return 0.027 / (1.0 + v["量化精度"] * 0.1)

static func queue_size(v: Dictionary) -> int:
	return mini(8, 3 + floori(v["上下文容量"] / 12.0))
