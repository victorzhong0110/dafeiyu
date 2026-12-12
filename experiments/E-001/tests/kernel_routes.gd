extends SceneTree
const Field = preload("res://scripts/field.gd")
const Scene = preload("res://main.tscn")
const State = Field.State
const Stats = Field.Stats
const World = Field.World
const Slots = Field.Slots
const Weapon = Field.Weapon
const Projectile = preload("res://scripts/combat/projectile.gd")
const Status = preload("res://scripts/affixes/status_system.gd")
var field: Field
var slots: Slots
var failures := 0
var assertions := 0
var history: Array = []

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func mount_scene() -> void:
	field = Scene.instantiate()
	field.slots = slots
	root.add_child(field)
	field.set_physics_process(false)

func frames(n: int) -> void:
	for i in n:
		field._physics_process(1.0/60.0)

func click_shot(target: Vector2) -> void:
	var facing := field.run.at.direction_to(target)
	for i in 65:
		if field.fire(facing):
			break
		frames(1)
	frames(52)

func editor_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	field._input(event)

func migrate() -> void:
	var old := {"schema":1,"cleaning":true,"stats":Stats.blank(),"bot":0,"relay":0,"packets":PackedInt32Array([0,4]),
		"bag":6,"bank":9,"module":true,"equipped":true,"tried":true,"anchor":true,"at":State.ANCHOR,"hp":74}
	for key in old.stats:
		old.stats[key] = int(State.RULES.grok_growth.get(key, 0))
	DirAccess.make_dir_recursive_absolute(slots.directory)
	var file := FileAccess.open(slots.path_for(0), FileAccess.WRITE)
	file.store_var(old)
	file.close()
	check(field.open_slot(0), "real v1 file opens through the slot picker")
	var s := field.run
	check(s.total_points() == 10 and s.bag == 6 and s.bank == 9 and s.hp == 74 and s.at == State.ANCHOR, "old progress migrated")
	check(s.equipped and s.module_tried and s.chapters.cleared.has("relay") and s.chapters.cleared.has("first_outpost"), "legacy weapon and objectives")
	field.world.take_damage(1000)
	check(s.bank == 13 and s.bag == 6, "legacy pending four deposited exactly once")
	field.show_menu()
	check(field.open_slot(0) and field.run.snapshot() == s.snapshot(), "migrated save opens twice")

func chain_route() -> void:
	check(field.open_slot(3), "isolated CoT slot")
	check(field.run.cot_unlocked() and not field.run.rsi.enabled(), "CoT-only gate")
	field.weapon.launched.connect(record_shot)
	field.run.at = World.TARGET - Vector2(100,0)
	editor_key(KEY_TAB)
	check(field.cot.editing and is_equal_approx(Engine.time_scale,0.15) and field.hud.panels.visible, "real key opens slow-time UI")
	editor_key(KEY_2)
	editor_key(KEY_3)
	editor_key(KEY_BACKSPACE)
	editor_key(KEY_1)
	editor_key(KEY_3)
	check(field.cot.queue == ["parallel","auto","focus"], "UI keys edit ordered queue")
	check(not field.cot.append("rag") and not field.cot.append("deflect"), "capacity and ownership limits")
	editor_key(KEY_TAB)
	check(is_equal_approx(Engine.time_scale,1.0) and field.cot.running, "release restores time before playback")
	frames(110)
	check(history == ["parallel","parallel","auto","focus"], "one weapon executes each scheduled attack in order")
	check(not field.cot.running and field.cot.queue.is_empty(), "queue drains without manual shots")
	editor_key(KEY_TAB)
	editor_key(KEY_2)
	field.world.take_damage(999)
	check(not field.cot.editing and Engine.time_scale == 1.0 and field.cot.queue.is_empty(), "death cancels planning and restores clock")
	editor_key(KEY_TAB)
	field.show_menu()
	check(Engine.time_scale == 1.0 and not field.hud.panels.visible, "slot change restores clock")
	field.weapon.launched.disconnect(record_shot)

func record_shot(_origin, _direction, spec: Dictionary) -> void:
	history.append(spec.attack)

func rsi_route() -> void:
	check(field.open_slot(4), "isolated RSI slot")
	var s := field.run
	check(s.total_points() == 100 and s.rsi.available() == 10 and s.stats["自我改进能力"] == 0 and not s.cot_unlocked(), "round one snapshot")
	editor_key(KEY_R)
	check(field.editing_rsi and field.hud.panels.visible, "home panel opens")
	var panel = field.hud.panels
	panel.amount.value = 6
	var proposed: Dictionary = panel.proposal()
	check(s.rsi.cost(s.stats,proposed) == 6 and s.rsi.available() == 10, "preview free")
	panel.commit_transfer()
	check(s.stats["自我改进能力"] == 6 and s.rsi.available() == 4 and s.rsi.fraction() == 0.1, "investing in self has no current-round bonus")
	panel.source.select(5)
	panel.dest.select(0)
	panel.amount.value = 3
	panel.commit_transfer()
	check(s.rsi.available() == 1 and s.stats["自我改进能力"] == 3 and s.total_points() == 100,"backward transfer incurs real cost")
	panel.commit_transfer()
	check(s.rsi.available() == 1 and s.stats["自我改进能力"] == 3, "overspend leaves vector untouched")
	var before := s.stats.duplicate()
	panel.future.select(6)
	panel.save_preference()
	check(s.stats == before and s.rsi.preference["自我改进能力"] == 1, "future preference has no retroactive effect")
	editor_key(KEY_R)
	s.at = World.ANCHOR
	check(not field.home.redistribute(s,before) and not field.home.prefer(s,{}), "field cannot edit RSI")
	field.world.take_damage(9999)
	field.show_menu()
	check(field.open_slot(4), "RSI slot reload")
	s = field.run
	check(s.stats == before and s.rsi.available() == 1 and s.rsi.preference["自我改进能力"] == 1, "death and disk preserve round and preference")
	for i in 10:
		s.rsi.earn(s.stats,{"算力吞吐":0.1})
	check(is_equal_approx(s.total_points(),101) and is_equal_approx(s.stats["自我改进能力"],3.1), "tiny gains retain precision and total")
	s.at = World.ANCHOR
	for i in range(5): click_shot(World.BOT)
	s.at = World.RELAY - Vector2(100,0)
	for i in 3: click_shot(World.RELAY)
	check(s.chapters.cleared.has("first_outpost") and s.rsi.rounds.size() == 2, "first completed outpost starts next round in the real encounter")
	check(s.rsi.fraction() > 0.1 and is_equal_approx(s.rsi.start_total,s.total_points()), "next round uses new self and total")
	var left := s.rsi.available()
	s.finish_outpost()
	check(is_equal_approx(left,s.rsi.available()) and s.rsi.rounds.size() == 2, "repeat encounter cannot refresh budget")
	var capped := State.new()
	capped.stats["自我改进能力"] = 50
	capped.stats["参数规模"] = 50
	capped.rsi.start("threshold",capped.stats)
	var weights := Stats.blank()
	weights["量化精度"] = 1
	capped.rsi.set_preference(weights)
	capped.rsi.earn(capped.stats,{"上下文容量":10})
	check(capped.rsi.available() == 30 and capped.stats["上下文容量"] == 7 and capped.stats["量化精度"] == 3, "30% cap gives teacher seven and preference three")

func wait_for_opening() -> void:
	for frame in 150:
		if field.world.boss.active and not field.world.boss.shield:
			return
		frames(1)
	check(false, "live boss must expose a firing window")

func boss_route() -> void:
	check(field.open_slot(5), "normal story slot opens")
	check(not field.run.cleaning_unlocked and not field.run.cot_unlocked() and not field.run.rsi.enabled(), "fresh story gates")
	editor_key(KEY_TAB)
	check(Engine.time_scale == 1.0 and not field.cot.editing, "normal slot cannot open CoT early")
	field.run.at = World.BOSS_AT
	field.interact()
	check(not field.world.boss.active, "boss gate respects exterior")
	field.run.at = World.ANCHOR
	for i in 5: click_shot(World.BOT)
	field.run.at = State.HOME
	editor_key(KEY_Q)
	check(field.run.cleaning_unlocked, "normal story turns in cleaning quest at home")
	for target in [World.RELAY,World.POWER,World.COOLING]:
		field.run.at = target - Vector2(90,0)
		for i in 3: click_shot(target)
	check(field.run.chapters.colossus_offline(), "three destroyed facilities disable Colossus")
	var initial_points := field.run.total_points()
	for attempt in 3:
		field.run.at = World.BOSS_AT - Vector2(90,0)
		field.interact()
		var boss := field.world.boss
		check(boss.active and boss.hp == 10 and boss.phase == 1 and boss.shield and boss.offline, "full retry with exterior conditions")
		field.run.at = World.BOSS_AT - Vector2(50,0)
		check(field.fire(Vector2.RIGHT), "shield shot launched")
		frames(15)
		check(boss.hp == 10, "initial shield absorbs real projectile")
		for i in 3:
			wait_for_opening()
			click_shot(World.BOSS_AT)
		check(boss.phase == 2 and boss.hp == 4, "same attempt reaches phase two at forty percent")
		field.world.take_damage(9999)
		check(not boss.active and field.run.total_points() == initial_points and not field.run.cot_unlocked(), "failed attempt grants no reward or unlock")
		if attempt == 1:
			field.show_menu()
			field.free()
			mount_scene()
			check(field.open_slot(5) and field.run.chapters.colossus_offline(), "fresh scene reload keeps the three exterior facilities")
	field.run.at = World.BOSS_AT - Vector2(80,0)
	field.interact()
	for i in 5:
		wait_for_opening()
		click_shot(World.BOSS_AT)
	check(field.run.cot_unlocked() and field.run.total_points() == initial_points + 10, "single-attempt victory unlocks CoT and pays once")
	var inventory := field.run.bank
	check(field.run.loot.total() == 6, "boss noise has its own persistent world drop")
	field.world.take_damage(9999)
	field.show_menu()
	field.open_slot(5)
	field.run.at = World.BOSS_AT
	field.interact()
	check(not field.world.boss.active and field.run.bank == inventory + 6 and field.run.loot.total() == 0 and not field.run.win_grok(World.BOSS_AT), "post-victory death and load preserve one reward")
	field.run.at = World.SHELL - Vector2(80,0)
	click_shot(World.SHELL)
	check(field.run.rsi.enabled() and field.run.rsi.rounds.size() == 1, "Gemini shell unlocks first story RSI round")
	check(field.open_slot(2) and not field.run.rsi.enabled() and not field.run.cleaning_unlocked, "lab and campaign gates cannot leak to C")

func extensions() -> void:
	var s := State.new()
	s.chapters.delegate(["grok_guard"],"source")
	s.hit_bot(999)
	check(s.bot_hp == 0 and s.total_points() == 0 and s.packets == PackedInt32Array([0,0]), "tagged target denies both rewards even for player last hit")
	s.chapters.delegate(["grok_guard"],"source")
	check(s.chapters.constellation.get("source") == ["grok_guard"] and s.chapters.personal_yield("other"), "one expansion per marked target only")
	s.chapters.cut_source("source")
	check(s.chapters.constellation.is_empty() and not s.chapters.personal_yield("grok_guard"), "cut source retracts expansion without laundering ownership")
	check(not s.Chapters.guard_break(false,true) and not s.Chapters.guard_break(true,false) and s.Chapters.guard_break(true,true),"OpenAI window needs an attack, independent of RSI history")
	check(s.Chapters.gate_result(false,false,true) == "held" and s.Chapters.gate_result(true,true,false) == "breached", "defensive tie holds the gate; committed counterattack breaks it")
	var zone := Rect2(1,1,40,40)
	check(s.Chapters.scan(Vector2.ZERO,zone,false,false) == "outside" and s.Chapters.scan(Vector2(10,10),zone,true,true) == "red" and s.Chapters.scan(Vector2(10,10),zone,true,false) == "clear", "Claude area and red-light detectors")
	check(not s.chapters.set_mode(s.Chapters.Mode.EndlessMode), "story blocks early Endless")
	for key in ["dsh","harness","compression"]:
		s.chapters.set(key, func(context): context["called"] = true)
		check(not s.chapters.run_extension(key,{}), "story blocks hook " + key)
	s.chapters.mark("claude_victory")
	check(s.chapters.set_mode(s.Chapters.Mode.EndlessMode), "postgame mode opens")
	for key in ["dsh","harness","compression"]:
		var context := {}
		check(s.chapters.run_extension(key,context) and context.has("called"), "postgame dispatch " + key)
	var state := Status.new(Stats.CATALOG.enemy_states)
	check(state.apply("overheat") and state.factor("clock") == 0 and not state.apply("oom"), "typed enemy status and cooldown stop")
	state.tick(1.2)
	check(state.factor("clock") == 1 and state.apply("hallucination") and state.aim_offset() != 0, "expiry restores clock, hallucination changes aim")
	state.clear()
	check(state.remaining.is_empty(), "status cleanup")
	var base := Stats.blank()
	var altered := base.duplicate()
	altered["参数规模"] = 12
	altered["量化精度"] = 8
	altered["算力吞吐"] = 4
	check(Stats.power(altered) > Stats.power(base) and Stats.interval(altered) < Stats.interval(base) and Stats.dispersion(altered) < Stats.dispersion(base) and Stats.movement(altered) < Stats.movement(base), "weapon formulas and memory bottleneck")
	altered["上下文容量"] = 12
	check(Stats.bag_capacity(altered) > Stats.bag_capacity(base) and Stats.queue_size(altered) > Stats.queue_size(base), "context changes inventory, queue and HP")
	var gun := Weapon.new()
	var fast := Stats.blank()
	fast["算力吞吐"] = 120.0
	var player := Status.new(Stats.CATALOG.player_states)
	gun.overloaded.connect(func(): player.apply("oom"))
	for shot in 14:
		gun.fire(Vector2.ZERO, Vector2.RIGHT, "auto", fast)
		gun.tick(0.071)
	check(player.remaining.has("oom") and player.factor("clock") == 0, "sustained high throughput can overload a low-context weapon")
	player.tick(1.3)
	check(player.factor("clock") == 1, "OOM expires and permits firing again")
	var projectile := Projectile.new()
	projectile.configure(Vector2.ZERO,Vector2.RIGHT,{"power":1,"speed":1500.0,"range":300.0,"radius":5.0,"pierce":1})
	var hits: Array = []
	projectile.advance(0.2,[{"id":"far","at":Vector2(190,2),"radius":3},{"id":"near","at":Vector2(75,7),"radius":3}],func(id,_p,_at): hits.append(id))
	check(hits == ["near","far"] and projectile.finished, "swept disk hits in distance order, including glancing hit, without tunneling")
	projectile.free()
	var seeker := Projectile.new()
	seeker.configure(Vector2.ZERO, Vector2.RIGHT, {"power":1,"speed":100.0,"range":300.0,"radius":5.0,"steer":3.0})
	seeker.advance(0.08,[{"id":"off_axis","at":Vector2(70,40),"radius":10.0}],func(_id,_p,_at): pass)
	check(seeker.velocity.y > 0 and seeker.position.x > 0 and not seeker.tail.is_empty(), "RAG curves in flight and records a trail")
	seeker.free()
	var ricochet := Projectile.new()
	ricochet.configure(Vector2.ZERO,Vector2.RIGHT,{"power":1,"speed":400.0,"range":300.0,"radius":5.0,"bounce":1})
	var targets := [{"id":"first","at":Vector2(35,0),"radius":5.0},{"id":"second","at":Vector2(40,50),"radius":5.0}]
	hits.clear()
	for i in 20:
		ricochet.advance(0.03,targets,func(id,_p,_at): hits.append(id))
	check(hits == ["first","second"] and ricochet.finished, "deflection reaches a different target without paying twice")
	ricochet.free()

func campaign_guidance() -> void:
	# Enter through the same horizontal line that the arrows show. Only this
	# fixture settles the guard directly; the target must take live shots.
	for first in ["parallel", "focus", "rag", "deflect"]:
		check(field.open_slot(5, true), "fresh campaign " + first)
		var s := field.run
		s.hit_bot(5)
		for step in 300:
			if s.at.x >= 1150: break
			field.world.walk(Vector2.RIGHT, 1.0/60.0)
			frames(1)
		check(s.bag == 6 and s.loot.total() == 4, "straight route funds one craft")
		s.at = State.HOME
		field.interact()
		check(field.hud.goal().contains("Q"), "quest before cleaning")
		editor_key(KEY_Q)
		for i in 4:
			if field.home.selection == first:
				break
			editor_key(KEY_F)
		field.interact()
		field.interact()
		check(s.mounted == first and field.hud.goal().contains("标靶"), "trial offered for " + first)
		s.at = World.TARGET - Vector2(100,0)
		click_shot(World.TARGET)
		check(s.trial_complete() and field.hud.goal().contains("节点"), "trial confirmed by impact " + first)
		check(s.module_tried == (first == "parallel"), "A retains its specific double-shot marker")
		field.show_menu()
		check(field.open_slot(5) and field.run.trial_complete(), "trial survives reload " + first)
	check(field.open_slot(5, true), "new optional route")
	check(not field.run.record_trial("auto") and not field.run.record_trial("focus"), "starter and unowned attacks cannot complete a trial")
	var skipped := field.run
	skipped.hit_bot(5)
	skipped.collect("grok_guard/1")
	field.interact()
	editor_key(KEY_Q)
	check(field.hud.goal().contains("再拾取 2 份"), "four units need two more")
	skipped.chapters.mark("power")
	check(not field.hud.goal().contains("供电") and field.hud.goal().contains("散热"), "only live nodes listed")
	skipped.chapters.mark("relay")
	skipped.chapters.mark("cooling")
	check(field.hud.goal().contains("试验门"), "no mandatory trial")
	check(skipped.win_grok(World.BOSS_AT) and field.hud.goal().contains("托管壳"), "next objective after Grok")
	skipped.complete("gemini_released")
	field.show_menu()
	check(field.open_slot(5) and field.hud.goal().contains("按 R") and not field.hud.notice.text.contains("击败哨兵"), "reload completed story without stale directions")

func rsi_feedback() -> void:
	check(field.open_slot(5, true), "fresh story for threshold preview")
	var s := field.run
	s.hit_bot(5)
	s.win_grok(World.BOSS_AT)
	s.complete("gemini_released")
	editor_key(KEY_R)
	var panel = field.hud.panels
	panel.amount.value = 0.1
	check(panel.preview.text.contains("伤害 3→2") and panel.preview.text.contains("下一轮"), "shows power cliff and delayed benefit")
	check(s.rsi.available() == 2 and Stats.power(s.stats) == 3, "preview does not move points")
	panel.commit_transfer()
	check(Stats.power(s.stats) == 2 and is_equal_approx(s.rsi.available(),1.9), "commit agrees with preview")
	check(field.open_slot(4, true), "fresh RSI capacity test")
	s = field.run
	s.hit_bot(5)
	s.collect("grok_guard/0")
	s.collect("grok_guard/1")
	editor_key(KEY_R)
	panel.source.select(2)
	panel.amount.value = 0.1
	check(s.bag == 10 and s.bank == 0 and panel.preview.text.contains("容量 10→9") and panel.preview.text.contains("1 份噪声"), "overflow disclosed without moving cargo")
	panel.amount.value = 11
	panel.commit_transfer()
	check(s.bag == 10 and s.bank == 0 and s.rsi.available() == 10, "rejected proposal leaves inventory and budget untouched")
	panel.amount.value = 0.1
	panel.commit_transfer()
	check(s.bag == 9 and s.bank == 1 and panel.outcome.text.contains("1 份"), "only excess is stored")
	var old := s.snapshot()
	old.bag = 10
	old.bank = 0
	var recovered := State.new()
	check(recovered.restore(old) and recovered.bag == 9 and recovered.bank == 1, "pre-fix overfull v2 saves keep the total")
	field.show_menu()
	check(field.open_slot(4) and field.run.bag == 9 and field.run.bank == 1, "no second deposit on reload")
	field.interact()
	check(field.run.bag == 0 and field.run.bank == 10, "manual deposit accounts for all ten")

func verify() -> void:
	slots = Slots.new("user://kernel-qa-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	mount_scene()
	migrate()
	chain_route()
	rsi_route()
	boss_route()
	extensions()
	campaign_guidance()
	rsi_feedback()
	field.show_menu()
	field.free()
	for i in 6:
		DirAccess.remove_absolute(slots.path_for(i))
	DirAccess.remove_absolute(slots.directory)
	print("Kernel: %d assertions, %d failures" % [assertions,failures])
	quit(1 if failures else 0)
