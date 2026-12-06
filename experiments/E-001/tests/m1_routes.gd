extends SceneTree
## Drives the production scene; each run writes only to a new temporary slot directory.
const Field = preload("res://scripts/field.gd")
const Slots = preload("res://scripts/slots.gd")
const SCENE = preload("res://main.tscn")

var field: Field
var slots: Slots
var failures := 0
var assertions := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		printerr("FAIL: ", label)
		failures += 1

func enter_scene() -> void:
	field = SCENE.instantiate()
	field.slots = slots
	root.add_child(field)
	field.set_physics_process(false)

func step_at(pos: Vector2) -> void:
	field.run.at = pos
	field._physics_process(1.0 / 60.0)

func volley_at(target: Vector2, shots: int) -> void:
	for i in shots:
		field.fire(field.run.at.direction_to(target))
		for frame in 24:
			field._physics_process(1.0 / 60.0)
	for frame in 50:
		field._physics_process(1.0 / 60.0)

func defeat_guard() -> void:
	step_at(field.World.ANCHOR)
	check(field.run.anchor_lit, "checkpoint lit")
	volley_at(field.World.BOT, field.State.RULES.bot_health)
	check(field.run.bot_hp == 0 and field.run.total_points() == 10, "fixed guard pays 10 on kill")
	check(field.run.packets == PackedInt32Array([6, 4]), "two identifiable ground packets")
	check(field.run.stats["参数规模"] == 3 and field.run.stats["算力吞吐"] == 4 and field.run.stats["显存带宽"] == 3, "Grok source vector")
	check(not field.run.hit_bot(1) and field.run.total_points() == 10, "settled source pays only once")
	step_at(field.World.LOOT[0])
	step_at(field.World.LOOT[1])
	check(field.run.bag == 6 and field.run.packets == PackedInt32Array([0, 4]), "full bag leaves four on ground")

func die_on_hazard() -> void:
	step_at(field.World.HAZARD)
	for i in 3:
		field._physics_process(0.65)
	check(field.run.at == field.World.ANCHOR and field.run.hp == field.State.RULES.player_health, "hazard revives at checkpoint")

func verify() -> void:
	slots = Slots.new("user://m1-qa-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	enter_scene()
	check(field.open_slot(0), "open A")
	var initial := field.run.snapshot()
	defeat_guard()
	field.interact()
	check(field.run.bag == 6 and field.run.bank == 0, "deposit requires home")
	step_at(field.World.HOME)
	field.interact()
	check(field.run.bag == 0 and field.run.bank == 6, "A deposit")
	field.interact()
	check(field.run.module_owned and not field.run.equipped and field.run.bank == 0 and field.run.total_points() == 10, "A wash consumes noise without adding growth")
	field.interact()
	check(field.run.equipped, "A equips at home")
	step_at(field.World.TARGET - Vector2(100, 0))
	field.world.flight.clear()
	field.weapon.cooldown = 0
	field.fire(Vector2.RIGHT)
	var bubbles := field.world.flight.get_children().filter(func(b): return not b.finished)
	check(bubbles.size() == 2 and not field.run.module_tried, "A emits two physical bubbles before impact")
	for frame in 18:
		field._physics_process(1.0 / 60.0)
	check(field.run.module_tried, "A hits target after flight")
	field.show_menu()
	var saved_a := field.run.snapshot()
	check(field.open_slot(1) and field.run.snapshot() == initial, "routes A and B have identical starts")
	defeat_guard()
	volley_at(field.World.RELAY, field.State.RULES.relay_health)
	check(field.run.relay_hp == 0 and field.run.bank == 0, "B dismantles relay before dying")
	var before_death := field.run.snapshot()
	field.show_menu()
	check(field.open_slot(1) and field.run.snapshot() == before_death, "re-entry before death restores pending four")
	var prior_inventory := Field.State.new()
	check(prior_inventory.restore(before_death), "restore a checkpoint with pre-existing inventory")
	prior_inventory.bank = 9
	check(prior_inventory.respawn() == 4 and prior_inventory.bank == 13 and prior_inventory.bag == 6, "deposit adds four to existing inventory")
	check(prior_inventory.respawn() == 0 and prior_inventory.bank == 13, "pre-existing inventory stays intact on repeat death")
	die_on_hazard()
	check(field.run.total_points() == 10 and field.run.bag == 6 and field.run.bank == 4, "B growth 10, bag 6, bank +4")
	check(field.run.bot_hp == 0 and field.run.relay_hp == 0 and field.run.packets == PackedInt32Array([0, 0]), "B keeps cleared objectives, settles both packets")
	var first_death := field.run.snapshot()
	die_on_hazard()
	check(field.run.snapshot() == first_death, "second death changes no persistent value")
	field.show_menu()
	field.free()
	enter_scene()
	for i in 2:
		check(field.open_slot(1) and field.run.snapshot() == first_death, "fresh scene / reload retains exact B snapshot")
		step_at(field.World.LOOT[1])
		check(field.run.bag == 6 and field.run.bank == 4, "settled ground packet cannot be collected")
		step_at(field.World.ANCHOR)
		field.show_menu()
	check(field.open_slot(0) and field.run.snapshot() == saved_a, "B activity leaves A untouched")
	die_on_hazard()
	check(field.run.equipped and field.run.module_owned and field.run.module_tried, "death preserves equipment and completed weapon trial")
	field.show_menu()
	check(field.open_slot(2) and not field.run.cleaning_unlocked, "C opens with cleaning locked")
	defeat_guard()
	step_at(field.World.HOME)
	field.interact()
	field.interact()
	check(field.run.bag == 0 and field.run.bank == 6 and not field.run.module_owned and not field.run.equipped, "locked profile stores but cannot spend noise")
	field.show_menu()
	check(field.open_slot(2) and field.run.bank == 6 and not field.run.cleaning_unlocked, "locked profile persists")
	field.show_menu()
	field.free()
	for i in 3:
		DirAccess.remove_absolute(slots.path_for(i))
	DirAccess.remove_absolute(slots.directory)
	print("M1 routes: %d assertions, %d failures" % [assertions, failures])
	quit(1 if failures else 0)
