extends RefCounted
## Per-slot campaign state; packets use fixed source slots on the M1 map.
const RULES = preload("res://data/m1.tres")
const HOME := Vector2(210, 325)
const ANCHOR := Vector2(760, 335)
const SCHEMA := 1

var cleaning_unlocked := true
var stats := {"参数规模": 0, "算力吞吐": 0, "上下文容量": 0, "显存带宽": 0, "量化精度": 0, "自我改进能力": 0}
var bot_hp: int = RULES.bot_health
var relay_hp: int = RULES.relay_health
var packets := PackedInt32Array([0, 0])
var bag := 0
var bank := 0
var module_owned := false
var module_tried := false
var equipped := false
var anchor_lit := false
var at := HOME
var hp: int = RULES.player_health

func total_points() -> int:
	var total := 0
	for value in stats.values():
		total += int(value)
	return total

func hit_bot(amount: int) -> bool:
	if bot_hp == 0:
		return false
	bot_hp = maxi(0, bot_hp - amount)
	if bot_hp == 0:
		for key in RULES.grok_growth:
			stats[key] += RULES.grok_growth[key]
		packets = RULES.packet_sizes.duplicate()
	return true

func collect(index: int) -> int:
	var quantity := mini(packets[index], RULES.bag_capacity - bag)
	bag += quantity
	packets[index] -= quantity
	return quantity

func respawn() -> int:
	var delivered := 0
	for i in packets.size():
		delivered += packets[i]
		packets[i] = 0
	bank += delivered
	at = ANCHOR if anchor_lit else HOME
	hp = RULES.player_health
	return delivered

func deposit() -> int:
	var amount := bag
	bank += bag
	bag = 0
	return amount

func clean() -> bool:
	if not cleaning_unlocked or module_owned or bank < RULES.module_cost:
		return false
	bank -= RULES.module_cost
	module_owned = true
	return true

func toggle_module() -> bool:
	if not module_owned:
		return false
	equipped = not equipped
	return true

func snapshot() -> Dictionary:
	return {"schema": SCHEMA, "cleaning": cleaning_unlocked, "stats": stats.duplicate(),
		"bot": bot_hp, "relay": relay_hp, "packets": packets.duplicate(), "bag": bag, "bank": bank,
		"module": module_owned, "tried": module_tried, "equipped": equipped, "anchor": anchor_lit, "at": at, "hp": hp}

func restore(d: Dictionary) -> bool:
	var shape := snapshot()
	for key in shape:
		if not d.has(key) or typeof(d[key]) != typeof(shape[key]):
			return false
	if d.schema != SCHEMA or d.packets.size() != packets.size() or not d.at.is_finite():
		return false
	for key in stats:
		if typeof(d.stats.get(key)) != TYPE_INT or d.stats[key] < 0:
			return false
	if d.bag < 0 or d.bag > RULES.bag_capacity or d.bank < 0 or d.hp <= 0 or d.hp > RULES.player_health:
		return false
	if d.bot < 0 or d.bot > RULES.bot_health or d.relay < 0 or d.relay > RULES.relay_health or (d.equipped and not d.module):
		return false
	for i in packets.size():
		if d.packets[i] < 0 or d.packets[i] > RULES.packet_sizes[i]:
			return false
	cleaning_unlocked = d.cleaning
	stats = d.stats.duplicate()
	bot_hp = d.bot
	relay_hp = d.relay
	packets = d.packets.duplicate()
	bag = d.bag
	bank = d.bank
	module_owned = d.module
	module_tried = d.tried
	equipped = d.equipped
	anchor_lit = d.anchor
	at = d.at
	hp = d.hp
	return true
