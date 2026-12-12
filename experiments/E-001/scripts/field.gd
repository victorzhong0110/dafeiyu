extends Node2D
## Composition root. Routes input and connects simulation, storage and UI.
const State = preload("res://scripts/run_state.gd")
const Slots = preload("res://scripts/slots.gd")
const World = preload("res://scripts/world/world.gd")
const Home = preload("res://scripts/world/home_base.gd")
const Weapon = preload("res://scripts/combat/weapon.gd")
const Chain = preload("res://scripts/combat/cot_scheduler.gd")
const Stats = State.Stats
var slots := Slots.new()
var run: State
var world := World.new()
var home := Home.new()
var weapon := Weapon.new()
var cot := Chain.new()
var active_slot := -1
var menu := true
var editing_rsi := false
var storage_error := ""
var hint := ""
var hint_time := 0.0
var position_timer := 0.0
var last_saved_pos := Vector2.ZERO
@onready var hud = $HUD
@onready var camera: Camera2D = $Camera

func _ready() -> void:
	add_child(world)
	weapon.launched.connect(world.flight.launch)
	weapon.overloaded.connect(func():
		world.player_status.apply("oom")
		announce("显存溢出 · 等待武器冷却"))
	world.changed.connect(persist)
	world.notice.connect(announce)
	world.revived.connect(clear_controls)
	hud.bind(self)
	show_menu()

func close_editors() -> void:
	cot.cancel()
	world.player_status.remove("thinking")
	editing_rsi = false
	hud.close_panels()

func clear_controls() -> void:
	close_editors()
	weapon.cooldown = 0.0
	weapon.load_units = 0.0

func _exit_tree() -> void:
	cot.cancel()

func show_menu() -> void:
	if active_slot >= 0 and not persist():
		return
	clear_controls()
	menu = true
	hud.show_slots()

func open_slot(slot: int, fresh: bool = false) -> bool:
	if slot < 0 or slot >= hud.SLOT_NAMES.size():
		return false
	var next := State.new()
	var result := ERR_FILE_NOT_FOUND if fresh else slots.load_into(slot, next)
	if result == ERR_FILE_NOT_FOUND:
		next.seed(slot)
	elif result != OK:
		hud.menu_error("存档读取失败，可选其他档或确认重新开始")
		return false
	result = slots.save(slot, next)
	if result != OK:
		hud.menu_error("存档写入失败：" + error_string(result))
		return false
	clear_controls()
	run = next
	active_slot = slot
	menu = false
	world.bind(run)
	home.selection = "parallel"
	storage_error = ""
	last_saved_pos = run.at
	hud.show_play()
	update_camera()
	hint_time = 0.0
	if slot != 5:
		announce(["向东进入 Grok 前哨","满包后拆中继，再走进过载区","清洗锁定，可先带回噪声","按 Tab 编排思考链，数字键加入词条","小窝内按 R 编辑权重与未来成长"][slot])
	hud.refresh()
	return true

func persist() -> bool:
	var err := slots.save(active_slot, run)
	if err != OK:
		storage_error = "保存失败：" + error_string(err)
		return false
	last_saved_pos = run.at
	storage_error = ""
	return true

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT] and active_slot >= 0 and not menu:
		persist()

func _input(event: InputEvent) -> void:
	if menu or not event is InputEventKey or not event.pressed or event.echo:
		return
	var used := true
	match event.keycode:
		KEY_ESCAPE:
			if cot.editing or editing_rsi:
				close_editors()
			else:
				show_menu()
		KEY_TAB:
			if not editing_rsi: toggle_chain()
		KEY_R:
			if not cot.editing and not cot.running: toggle_rsi()
		_:
			used = false
	if used:
		get_viewport().set_input_as_handled()
		return
	if cot.editing:
		if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:
			var index: int = event.keycode - KEY_1
			if index < cot.palette.size(): cot.append(cot.palette[index])
		elif event.keycode == KEY_BACKSPACE:
			cot.undo()
		else:
			return
		get_viewport().set_input_as_handled()
	elif not editing_rsi:
		match event.keycode:
			KEY_E: interact()
			KEY_F: home.cycle(run)
			KEY_Q:
				if active_slot == 5 and home.turn_in(run):
					announce("清洗支线已完成")
					persist()

func toggle_chain() -> void:
	if cot.editing:
		cot.release()
		world.player_status.remove("thinking")
		hud.close_panels()
	elif cot.begin(run.cot_unlocked(), run.learned, Stats.queue_size(run.stats), Stats.interval(run.stats)):
		world.player_status.apply("thinking")
		hud.show_chain()
	elif not run.cot_unlocked():
		announce("击败 Grok 后解锁思考链")

func toggle_rsi() -> void:
	if editing_rsi:
		editing_rsi = false
		hud.close_panels()
	elif home.in_range(run) and run.rsi.enabled():
		editing_rsi = true
		hud.show_rsi()
	else:
		announce("RSI 需解锁，并在小窝整备台使用")

func fire(direction: Vector2, id: String = "") -> bool:
	if world.player_status.factor("clock") == 0:
		return false
	return weapon.fire(run.at, direction, run.mounted if id.is_empty() else id, run.stats, world.player_status.factor("spread"))

func interact() -> void:
	var message := home.operate(run)
	if not message.is_empty():
		announce(message)
		persist()
	else:
		world.interact()

func _physics_process(delta: float) -> void:
	if menu:
		return
	if not editing_rsi and not cot.editing:
		var move := Input.get_vector("walk_left","walk_right","walk_up","walk_down")
		world.walk(move, delta)
	update_camera()
	var cursor := get_global_mouse_position() - run.at
	if cursor.length_squared() > 1:
		world.aim = cursor.normalized()
	weapon.tick(delta * world.player_status.factor("clock"))
	if cot.running:
		cot.tick(delta, func(id): return fire(world.aim, id))
	elif not cot.editing and not editing_rsi and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		fire(world.aim)
	world.tick(delta)
	hint_time = maxf(0, hint_time - delta)
	position_timer += delta
	if position_timer >= 1.0:
		position_timer = 0
		if run.at != last_saved_pos: persist()
	hud.refresh()

func update_camera() -> void:
	var half_width := get_viewport_rect().size.x * 0.5
	camera.position = Vector2(clampf(run.at.x + 120, half_width, maxf(half_width, World.WORLD_WIDTH - half_width)), 304)
	camera.force_update_scroll()

func announce(message: String) -> void:
	hint = message
	hint_time = 3.5
