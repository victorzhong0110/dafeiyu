extends RefCounted
## Durable campaign aggregate. Live projectiles, status timers and boss attempts never enter this snapshot.
const Stats = preload("res://scripts/stats/vector.gd")
const RSI = preload("res://scripts/stats/rsi.gd")
const Chapters = preload("res://scripts/world/chapter_rules.gd")
const RULES = preload("res://data/m1.tres")
const HOME := Vector2(210, 325)
const ANCHOR := Vector2(760, 335)
const SCHEMA := 2
const Loot = preload("res://scripts/world/loot.gd")
const GUARD_DROPS := [Vector2(998, HOME.y), Vector2(1110,332)]
var stats := Stats.blank()
var rsi := RSI.new()
var chapters := Chapters.new()
var cleaning_unlocked := true
var learned := PackedStringArray(["auto"])
var mounted := "auto"
var module_tried := false # Original parallel-only trial, still used by route A.
var module_owned: bool:
	get: return learned.has("parallel")
var equipped: bool:
	get: return mounted == "parallel"
var bot_hp: int = RULES.bot_health
var relay_hp: int = RULES.relay_health
var loot := Loot.new()
var packets: PackedInt32Array:
	get: return PackedInt32Array([loot.amount("grok_guard/0"),loot.amount("grok_guard/1")])
var bag := 0
var bank := 0
var anchor_lit := false
var at := HOME
var hp: int = RULES.player_health

func seed(slot: int) -> void:
	cleaning_unlocked = slot not in [2, 5]
	if slot == 3:
		chapters.mark("cot_lab")
		bank = 18
		for id in ["parallel", "focus", "rag"]:
			craft(id)
	elif slot == 4:
		for key in ["参数规模", "算力吞吐", "上下文容量", "显存带宽", "量化精度"]:
			stats[key] = 20.0
		hp = Stats.max_hp(stats)
		rsi.start("rsi_lab", stats)

func cot_unlocked() -> bool:
	return chapters.cleared.has("grok_victory") or chapters.cleared.has("cot_lab")

func trial_complete() -> bool:
	return module_tried or chapters.cleared.has("module_trial")

func record_trial(attack: String) -> bool:
	if attack == "auto" or not learned.has(attack):
		return false
	if attack == "parallel" and not module_tried:
		module_tried = true
		return true
	return not trial_complete() and chapters.mark("module_trial")

func total_points() -> float:
	return Stats.total(stats)

func complete(id: String) -> bool:
	if not chapters.mark(id):
		return false
	if rsi.enabled() or id == "gemini_released":
		rsi.start(id, stats)
	return true

func finish_outpost() -> void:
	if bot_hp == 0 and relay_hp == 0:
		complete("first_outpost")

func settle_reward(id: String, teacher: Dictionary, positions: Array, amounts: PackedInt32Array) -> bool:
	if positions.size() != amounts.size() or not chapters.personal_yield(id) or not chapters.mark("reward/" + id):
		return false
	rsi.earn(stats, teacher)
	for i in positions.size():
		loot.place("%s/%d" % [id,i], positions[i], amounts[i])
	return true

func hit_bot(amount: int) -> bool:
	if bot_hp == 0 or amount <= 0:
		return false
	bot_hp = maxi(0, bot_hp - amount)
	if bot_hp == 0:
		settle_reward("grok_guard", RULES.grok_growth, GUARD_DROPS, RULES.packet_sizes)
		finish_outpost()
	return true

func win_grok(drop_at: Vector2) -> bool:
	if chapters.cleared.has("grok_victory"):
		return false
	settle_reward("grok_boss", RULES.grok_growth, [drop_at], PackedInt32Array([RULES.module_cost]))
	return complete("grok_victory")

func collect(id: String) -> int:
	var quantity := loot.take(id, Stats.bag_capacity(stats) - bag)
	bag += quantity
	return quantity

func respawn() -> int:
	var delivered := loot.settle_all()
	bank += delivered
	at = ANCHOR if anchor_lit else HOME
	hp = Stats.max_hp(stats)
	return delivered

func deposit() -> int:
	var amount := bag
	bank += bag
	bag = 0
	return amount

func overflow_for(proposed: Dictionary) -> int:
	return maxi(0, bag - Stats.bag_capacity(proposed))

func store_overflow() -> int:
	var excess := overflow_for(stats)
	bag -= excess
	bank += excess
	return excess

func craft(id: String) -> bool:
	if not cleaning_unlocked or learned.has(id) or not Stats.CATALOG.attacks.has(id) or bank < RULES.module_cost:
		return false
	bank -= RULES.module_cost
	learned.append(id)
	return true

func snapshot() -> Dictionary:
	return {"schema":SCHEMA, "cleaning":cleaning_unlocked, "stats":stats.duplicate(),
		"bot":bot_hp, "relay":relay_hp, "drops":loot.entries.duplicate(true), "bag":bag, "bank":bank,
		"learned":learned.duplicate(), "mounted":mounted, "tried":module_tried, "anchor":anchor_lit,
		"at":at, "hp":hp, "rsi":rsi.snapshot(), "world":chapters.snapshot()}

func migrate_v1(old: Dictionary) -> Dictionary:
	if typeof(old.get("module")) != TYPE_BOOL or typeof(old.get("equipped")) != TYPE_BOOL or (old.equipped and not old.module):
		return {}
	var d := old.duplicate(true)
	d.schema = SCHEMA
	d.learned = PackedStringArray(["auto", "parallel"] if old.module else ["auto"])
	d.mounted = "parallel" if old.equipped else "auto"
	var past := Chapters.new()
	if typeof(old.get("packets")) != TYPE_PACKED_INT32_ARRAY or old.packets.size() != 2:
		return {}
	var items := Loot.new()
	for i in old.packets.size():
		if old.packets[i] < 0 or old.packets[i] > RULES.packet_sizes[i]:
			return {}
		items.place("grok_guard/%d" % i, GUARD_DROPS[i], old.packets[i])
	d.drops = items.entries
	if old.get("bot") == 0:
		past.mark("reward/grok_guard")
	if old.get("relay") == 0:
		past.mark("relay")
		if old.get("bot") == 0:
			past.mark("first_outpost")
	d.world = past.snapshot()
	d.rsi = RSI.new().snapshot()
	return d

func restore(raw: Dictionary) -> bool:
	var d := migrate_v1(raw) if raw.get("schema") == 1 else raw
	var shape := snapshot()
	for key in shape:
		if typeof(d.get(key)) != typeof(shape[key]):
			return false
	if d.schema != SCHEMA or not Stats.valid(d.stats) or not d.at.is_finite():
		return false
	if d.bag < 0 or d.bank < 0 or d.hp <= 0 or d.hp > Stats.max_hp(d.stats):
		return false
	if d.bot < 0 or d.bot > RULES.bot_health or d.relay < 0 or d.relay > RULES.relay_health:
		return false
	if not d.learned.has("auto") or not d.learned.has(d.mounted):
		return false
	for id in d.learned:
		if not Stats.CATALOG.attacks.has(id):
			return false
	var next_loot := Loot.new()
	if not next_loot.restore(d.drops):
		return false
	var next_rsi := RSI.new()
	var next_world := Chapters.new()
	if not next_rsi.restore(d.rsi) or not next_world.restore(d.world):
		return false
	rsi = next_rsi
	chapters = next_world
	cleaning_unlocked = d.cleaning
	stats = d.stats.duplicate()
	bot_hp = d.bot
	relay_hp = d.relay
	loot = next_loot
	bag = d.bag
	bank = d.bank
	store_overflow() # Prior v2 snapshots could contain more than the reduced capacity.
	learned = d.learned.duplicate()
	mounted = d.mounted
	module_tried = d.tried
	anchor_lit = d.anchor
	at = d.at
	hp = d.hp
	return true
