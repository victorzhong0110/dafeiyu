extends Node2D
const State = preload("res://scripts/run_state.gd")
const Stats = State.Stats
const Sentry = preload("res://scripts/world/sentinel.gd")
const Boss = preload("res://scripts/world/boss_attempt.gd")
const Flight = preload("res://scripts/combat/flight.gd")
const Feedback = preload("res://scripts/world/feedback.gd")
const MapView = preload("res://scripts/map_view.gd")
const Status = preload("res://scripts/affixes/status_system.gd")
const RULES = State.RULES
const HOME := State.HOME
const ANCHOR := State.ANCHOR
const BOT := Vector2(1050, 275)
const RELAY := Vector2(1290, 350)
const HAZARD := Vector2(1460, 255)
const TARGET := Vector2(1570, 410)
const POWER := Vector2(1750, 300)
const COOLING := Vector2(1930, 390)
const BOSS_AT := Vector2(2180, 310)
const SHELL := Vector2(2510, 350)
const BOUNDARY := 650.0
const WORLD_WIDTH := 2700.0
const LOOT := State.GUARD_DROPS
signal changed
signal notice(message: String)
signal revived
var run: State
var sentry := Sentry.new()
var boss := Boss.new()
var player_status := Status.new(Stats.CATALOG.player_states)
var aim := Vector2.RIGHT
var hazard_timer := 0.0
var flashes := {}
var flight := Flight.new()
var feedback := Feedback.new()

func _ready() -> void:
	add_child(flight)
	add_child(feedback)
	flight.impact.connect(on_hit)

func bind(s: State) -> void:
	run = s
	reset_attempt()
	feedback.items.clear()
	queue_redraw()

func reset_attempt() -> void:
	flight.clear()
	boss.reset()
	sentry = Sentry.new()
	player_status.clear()
	hazard_timer = 0
	flashes.clear()
	aim = Vector2.RIGHT

func walk(move: Vector2, delta: float) -> void:
	run.at = (run.at + move.limit_length() * Stats.movement(run.stats) * delta).clamp(Vector2(45,150), Vector2(WORLD_WIDTH-45,490))

func target_list() -> Array:
	var targets := [{"id":"target","at":TARGET,"radius":24.0}]
	if run.bot_hp > 0:
		targets.append({"id":"bot","at":BOT,"radius":21.0})
	if run.relay_hp > 0:
		targets.append({"id":"relay","at":RELAY,"radius":24.0})
	for entry in [["power",POWER],["cooling",COOLING]]:
		if not run.chapters.cleared.has(entry[0]):
			targets.append({"id":entry[0],"at":entry[1],"radius":23.0})
	if boss.active:
		targets.append({"id":"boss","at":BOSS_AT,"radius":34.0})
	if run.chapters.cleared.has("grok_victory") and not run.chapters.cleared.has("gemini_released"):
		targets.append({"id":"shell","at":SHELL,"radius":27.0})
	return targets

func enemy_shot(origin: Vector2, direction: Vector2) -> void:
	flight.launch(origin, direction, {"power":RULES.beam_damage,"speed":305.0,"radius":7.0,"range":395.0,"hostile":true})

func interact() -> bool:
	if run.at.distance_to(BOSS_AT) > 135:
		return false
	if boss.enter(run.chapters.colossus_offline(), run.chapters.cleared.has("grok_victory")):
		notice.emit("试验门已开启 · 护盾熄灭时射击")
	elif not boss.active:
		notice.emit("首胜已记录" if run.chapters.cleared.has("grok_victory") else "先拆除中继、供电和散热")
	return true

func on_hit(id: String, bubble, point: Vector2) -> void:
	if id == "player":
		take_damage(bubble.power)
		return
	var message := "−%d" % bubble.power
	var save_needed := true
	match id:
		"bot":
			if not run.hit_bot(bubble.power):
				return
			sentry.statuses.apply(bubble.effect)
			if run.bot_hp == 0:
				if run.chapters.personal_yield("grok_guard"):
					feedback.add(BOT + Vector2(0,-34), "蒸馏 +10 基础点", Color("#a2ebe0"))
					feedback.add(LOOT[1] + Vector2(0,55), "地面噪声 6 + 4", Color("#ffd189"))
					notice.emit("10 点已入属性 · 地面噪声可拾取")
				else:
					notice.emit("托管目标已清除")
		"relay":
			if run.relay_hp <= 0: return
			run.relay_hp = maxi(0, run.relay_hp - bubble.power)
			if run.relay_hp == 0:
				run.chapters.mark("relay")
				run.finish_outpost()
				notice.emit("中继已拆 · 进度已保存")
		"power", "cooling":
			if not run.chapters.mark(id): return
			message = "设施停机"
		"target":
			save_needed = false
			message = "命中"
			if bubble.attack == "parallel" and not run.module_tried:
				run.module_tried = true
				save_needed = true
				notice.emit("并行弹丸命中标靶")
		"boss":
			save_needed = false
			if not boss.active: return
			if not boss.damage(bubble.power):
				message = "护盾"
			elif boss.hp == 0 and run.win_grok(BOSS_AT + Vector2(72,40)):
				save_needed = true
				message = "首胜 · CoT 解锁"
				notice.emit("思考链已解锁 · 东侧可验证 Gemini 托管壳")
		"shell":
			if run.chapters.cleared.has("grok_victory") and run.complete("gemini_released"):
				message = "RSI 解锁"
				notice.emit("托管壳已剥离 · 回小窝按 R")
	flashes[id] = 0.18
	feedback.add(point, message, Color("#ffc783"))
	if save_needed:
		changed.emit()

func take_damage(amount: int) -> void:
	run.hp = maxi(0, run.hp - amount)
	flashes["player"] = 0.2
	if run.hp == 0:
		var qty := run.respawn()
		reset_attempt()
		player_status.apply("cold")
		feedback.items.clear()
		notice.emit("New Chat · 地面 %d 份已寄存；随身 %d 份保留" % [qty, run.bag])
		revived.emit()
	else:
		feedback.add(run.at, "−%d" % amount, Color("#ff876f"))
	changed.emit()

func tick(delta: float) -> void:
	for key in flashes.keys():
		flashes[key] -= delta
		if flashes[key] <= 0:
			flashes.erase(key)
	player_status.tick(delta)
	if not run.anchor_lit and run.at.distance_to(ANCHOR) < 60:
		run.anchor_lit = true
		notice.emit("边界锚点已激活")
		changed.emit()
	for id in run.loot.entries:
		var packet: Dictionary = run.loot.entries[id]
		if packet.qty > 0 and run.at.distance_to(packet.at) < 27:
			var qty := run.collect(id)
			if qty > 0:
				notice.emit("随身噪声 +%d" % qty)
				changed.emit()
	sentry.tick(delta, BOT, run.at, run.bot_hp > 0, enemy_shot, RULES.warning_time)
	if boss.tick(delta):
		var facing := BOSS_AT.direction_to(run.at)
		enemy_shot(BOSS_AT, facing)
		if boss.phase == 2:
			enemy_shot(BOSS_AT, facing.rotated(0.2))
	if run.at.distance_to(HAZARD) < 62:
		hazard_timer += delta
		if hazard_timer >= 0.64:
			hazard_timer = 0
			take_damage(RULES.hazard_damage)
	else:
		hazard_timer = 0
	flight.tick(delta, target_list(), run.at)
	feedback.tick(delta)
	queue_redraw()

func _draw() -> void:
	MapView.draw_map(self)
