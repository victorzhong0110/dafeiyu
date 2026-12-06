extends Node2D
const State = preload("res://scripts/run_state.gd")
const Slots = preload("res://scripts/slots.gd")
const MapView = preload("res://scripts/map_view.gd")
const RULES = preload("res://data/m1.tres")
const HOME := State.HOME
const ANCHOR := State.ANCHOR
const BOT := Vector2(1050, 275)
const RELAY := Vector2(1290, 350)
const HAZARD := Vector2(1460, 255)
const TARGET := Vector2(1570, 410)
const BOUNDARY := 650.0
const LOOT := [Vector2(998, 294), Vector2(1110, 332)]
const WORLD_WIDTH := 1780.0

var slots := Slots.new()
var run: State
var active_slot := -1
var menu := true
var storage_error := ""
var aim := Vector2.RIGHT
var cooldown := 0.0
var enemy_wait := 1.0
var warning := -1.0
var locked_aim := Vector2.ZERO
var hazard_timer := 0.0
var target_flash := 0.0
var hit_flash := 0.0
var lines: Array[Dictionary] = []
var hint := ""
var hint_time := 0.0
var position_timer := 0.0
var last_saved_pos := Vector2.ZERO
@onready var hud = $HUD
@onready var camera: Camera2D = $Camera

func _ready() -> void:
	hud.bind(self)
	show_menu()

func show_menu() -> void:
	if active_slot >= 0 and not persist():
		return
	menu = true
	hud.show_slots()
	queue_redraw()

func open_slot(slot: int, fresh: bool = false) -> bool:
	var next := State.new()
	var result := OK
	if fresh:
		next.cleaning_unlocked = slot != 2
	else:
		result = slots.load_into(slot, next)
	if result != OK and result != ERR_FILE_NOT_FOUND:
		hud.menu_error("存档读取失败。可返回选择其他档，或确认重新开始。")
		return false
	result = slots.save(slot, next)
	if result != OK:
		hud.menu_error("存档写入失败：" + error_string(result))
		return false
	run = next
	active_slot = slot
	menu = false
	storage_error = ""
	last_saved_pos = run.at
	reset_transients()
	hud.show_play()
	update_camera()
	announce("沿东侧通路进入 Grok 前哨")
	hud.refresh()
	queue_redraw()
	return true

func reset_transients() -> void:
	warning = -1
	enemy_wait = 1
	hazard_timer = 0
	cooldown = 0
	lines.clear()
	aim = Vector2.RIGHT
	hit_flash = 0
	target_flash = 0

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

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not menu:
		match event.keycode:
			KEY_ESCAPE: show_menu()
			KEY_E: interact()

func _physics_process(delta: float) -> void:
	if menu:
		return
	var move := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var speed := float(RULES.base_speed) + 3.0 * int(run.stats["显存带宽"])
	run.at += move.normalized() * speed * delta
	run.at = run.at.clamp(Vector2(45, 150), Vector2(WORLD_WIDTH - 45, 490))
	update_camera()
	var cursor := get_global_mouse_position() - run.at
	if cursor.length_squared() > 1:
		aim = cursor.normalized()
	cooldown = maxf(0, cooldown - delta)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		fire(aim)
	if not run.anchor_lit and run.at.distance_to(ANCHOR) < 60:
		run.anchor_lit = true
		persist()
		announce("边界锚点已激活 · New Chat 在此复苏")
	update_loot()
	enemy_step(delta)
	if run.at.distance_to(HAZARD) < 62:
		hazard_timer += delta
		if hazard_timer >= 0.64:
			hazard_timer = 0
			take_damage(RULES.hazard_damage)
	else:
		hazard_timer = 0
	update_fx(delta)
	position_timer += delta
	if position_timer >= 1:
		position_timer = 0
		if run.at != last_saved_pos:
			persist()
	hud.refresh()
	queue_redraw()

func update_camera() -> void:
	var half_width := get_viewport_rect().size.x * 0.5
	camera.position = Vector2(clampf(run.at.x + 120, half_width, maxf(half_width, WORLD_WIDTH - half_width)), 304)
	camera.force_update_scroll()

func update_loot() -> void:
	for i in LOOT.size():
		if run.packets[i] > 0 and run.at.distance_to(LOOT[i]) < 27:
			var qty := run.collect(i)
			if qty > 0:
				persist()
				announce("已拾取 %d 份噪声 · 回窝后可存入" % qty)

func enemy_step(delta: float) -> void:
	if run.bot_hp == 0 or run.at.distance_to(BOT) > 345:
		warning = -1
		enemy_wait = 0.75
		return
	if warning >= 0:
		warning -= delta
		if warning <= 0:
			warning = -1
			enemy_wait = 1.1
			var end := BOT + BOT.direction_to(locked_aim) * 355
			add_line(BOT, end, Color("#ff7564"))
			if distance_to_ray(run.at, BOT, end) < 18:
				take_damage(RULES.beam_damage)
	else:
		enemy_wait -= delta
		if enemy_wait <= 0:
			locked_aim = run.at
			warning = RULES.warning_time

func take_damage(amount: int) -> void:
	run.hp = maxi(0, run.hp - amount)
	hit_flash = 0.18
	if run.hp == 0:
		var qty := run.respawn()
		reset_transients()
		update_camera()
		announce("New Chat · %d 份地面噪声已寄存，随身与据点进度已保留" % qty, 5)
	persist()

static func distance_to_ray(point: Vector2, start: Vector2, end: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, start, end))

func fire(direction: Vector2) -> void:
	if cooldown > 0 or direction.is_zero_approx():
		return
	cooldown = float(RULES.base_cooldown) / (1.0 + int(run.stats["算力吞吐"]) * 0.06)
	var forward := direction.normalized()
	if run.equipped:
		shoot_ray(forward.rotated(-0.055))
		shoot_ray(forward.rotated(0.055))
	else:
		shoot_ray(forward)

func shoot_ray(direction: Vector2) -> void:
	var start := run.at
	var end := start + direction * float(RULES.shot_range)
	var closest := ""
	var nearest_distance := INF
	for item in [["bot", BOT, run.bot_hp > 0], ["relay", RELAY, run.relay_hp > 0], ["target", TARGET, true]]:
		var point: Vector2 = item[1]
		if not item[2] or distance_to_ray(point, start, end) > 26:
			continue
		var distance := start.distance_to(point)
		if distance < nearest_distance:
			nearest_distance = distance
			closest = item[0]
	if closest != "":
		end = start + direction * nearest_distance
	var damage := 1 + int(int(run.stats["参数规模"]) / 3.0)
	match closest:
		"bot":
			run.hit_bot(damage)
			if run.bot_hp == 0:
				warning = -1
				announce("蒸馏 +%d 基础点 · 靠近地面噪声拾取" % run.total_points(), 4)
			persist()
		"relay":
			run.relay_hp = maxi(0, run.relay_hp - damage)
			if run.relay_hp == 0:
				announce("中继已拆 · 据点进度已记录")
			persist()
		"target":
			target_flash = 0.24
			if run.equipped and not run.module_tried:
				run.module_tried = true
				persist()
				announce("并行双束命中标靶")
	add_line(start + direction * 15, end, Color("#fbca67") if run.equipped else Color("#8de5db"))


func add_line(a: Vector2, b: Vector2, color: Color) -> void:
	lines.append({"a": a, "b": b, "color": color, "life": 0.13})

func update_fx(delta: float) -> void:
	for i in range(lines.size() - 1, -1, -1):
		lines[i].life -= delta
		if lines[i].life <= 0:
			lines.remove_at(i)
	target_flash = maxf(0, target_flash - delta)
	hit_flash = maxf(0, hit_flash - delta)
	hint_time = maxf(0, hint_time - delta)

func announce(message: String, duration: float = 3.0) -> void:
	hint = message
	hint_time = duration

func at_home() -> bool:
	return run.at.distance_to(HOME) < 88

func interact() -> void:
	if not at_home():
		return
	if run.bag > 0:
		announce("已存入小窝：%d 份噪声" % run.deposit())
	elif not run.module_owned:
		if run.clean():
			announce("清洗完成 · 获得并行双束，按 E 装配")
		elif not run.cleaning_unlocked:
			announce("未解锁清洗 · 噪声已安全存放")
		else:
			announce("并行双束需要 %d 份库存噪声" % RULES.module_cost)
	elif run.toggle_module():
		announce("已装配并行双束" if run.equipped else "已卸下并行双束")
	persist()

func goal() -> String:
	if run.bot_hp > 0:
		return "向东进入前哨，击败 Grok 哨兵 →"
	if run.bag == 0 and not run.module_owned and run.bank == 0:
		return "靠近菱形噪声拾取 · 数字表示份数"
	if active_slot == 1 and run.bag == RULES.bag_capacity:
		if run.packets[0] + run.packets[1] > 0:
			return "拆除东侧中继，再进入红色过载区 →" if run.relay_hp else "走进东侧红色过载区，观察复苏后的收益 →"
		return "地面噪声已寄存 · 可再进过载区或按 Esc 重载核对"
	if run.module_tried:
		return "并行双束已试射 · 可按 Esc 选择其他路线"
	if run.equipped:
		return "向东前往标靶，试射并行双束 →"
	if not run.cleaning_unlocked:
		return "回小窝存放噪声 · 此档清洗尚未解锁" if run.bag else "噪声已存入 · 此档清洗尚未解锁"
	return "返回小窝整备台，按 E 存入／清洗／装配 ←"

func _draw() -> void:
	MapView.draw_map(self)
