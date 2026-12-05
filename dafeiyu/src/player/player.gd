class_name PlayerFish
extends CharacterBody2D

const BODY_RADIUS := 16.0

var weapon: DistillWeapon
var status: StatusHost
var _aim := 0.0
var _iframe := 0.0
var _flash := 0.0

func _ready() -> void:
	add_to_group("player")
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.STRUCTURE
	z_index = 6
	var shape := CircleShape2D.new()
	shape.radius = BODY_RADIUS
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	status = StatusHost.new()
	status.name = "StatusHost"
	add_child(status)
	GameState.player_status = status
	var cold := GameState.status_effect(StatusEffectDef.Kind.COLD_START)
	if cold != null:
		status.apply(cold)
	weapon = DistillWeapon.new()
	weapon.name = "Weapon"
	add_child(weapon)
	if GameState.loadout != null:
		weapon.bind(GameState.loadout.weapon, GameState.loadout.default_attack)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_smoothed = true
	camera.zoom = Vector2(0.62, 0.62)
	if GameState.battlefield != null:
		var half := GameState.battlefield.arena_size * 0.5
		camera.limit_left = int(-half.x)
		camera.limit_top = int(-half.y)
		camera.limit_right = int(half.x)
		camera.limit_bottom = int(half.y)
	add_child(camera)
	camera.make_current()

func _physics_process(delta: float) -> void:
	_iframe = maxf(_iframe - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	if GameState.hp <= 0.0:
		velocity = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		return
	var aim := get_global_mouse_position() - global_position
	if aim.length_squared() > 1.0:
		_aim = aim.angle()
	if weapon != null:
		weapon.rotation = _aim
	velocity = _move_vector() * AffixSystem.move_speed()
	move_and_slide()
	_touch()
	queue_redraw()

func hurt(amount: float) -> void:
	if _iframe > 0.0 or GameState.hp <= 0.0 or amount <= 0.0:
		return
	GameState.hurt(amount)
	_iframe = 0.55
	_flash = 0.08
	Floater.spawn(global_position + Vector2(0, -36), str(int(round(amount))), Color(1, 0.45, 0.4))

func _touch() -> void:
	if _iframe > 0.0:
		return
	for node in get_tree().get_nodes_in_group("enemy"):
		if not node.has_method("touch_damage") or not node.has_method("body_radius"):
			continue
		var amount := float(node.touch_damage())
		if amount <= 0.0 or not node is Node2D:
			continue
		var reach := float(node.body_radius()) + BODY_RADIUS
		if global_position.distance_to((node as Node2D).global_position) <= reach:
			hurt(amount)
			return

func _move_vector() -> Vector2:
	var vector := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		vector.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		vector.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		vector.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		vector.y += 1.0
	return vector.normalized()

func _draw() -> void:
	var fill := Color(0.22, 0.78, 0.42)
	if GameState.hp <= 0.0:
		fill = Color(0.35, 0.38, 0.36)
	elif _flash > 0.0:
		fill = Color(1, 1, 1)
	draw_set_transform(Vector2.ZERO, _aim, Vector2.ONE)
	draw_colored_polygon(GrayDraw.ellipse(22, 14, 14), fill)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6, -9), Vector2(-22, -16), Vector2(-12, 0),
	]), Color(0.12, 0.48, 0.28))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6, 9), Vector2(-22, 16), Vector2(-12, 0),
	]), Color(0.12, 0.48, 0.28))
	var barrel := Color(0.9, 0.95, 0.86)
	if weapon != null and weapon.current_profile() != null:
		barrel = weapon.current_profile().color
	draw_rect(Rect2(16, -2.2, 14, 4.4), barrel)
	draw_circle(Vector2(10, -4), 2.2, Color(0.95, 0.98, 0.92))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if GameState.cot.active:
		draw_arc(Vector2.ZERO, 28, 0, TAU, 28, Color(0.6, 1, 0.72, 0.9), 2.0, true)
	var ratio := 0.0
	if GameState.max_hp > 0.0:
		ratio = GameState.hp / GameState.max_hp
	GrayDraw.bar(self, -34, 42, ratio, Color(0.35, 0.9, 0.5))
	GrayDraw.tag(self, "大肥鱼", Vector2(0, -46), 14, Color(0.86, 1, 0.9))
	if status.has(StatusEffectDef.Kind.COLD_START):
		GrayDraw.tag(self, "冷启动", Vector2(0, 44), 12, Color(0.7, 0.86, 1))
	elif GameState.cot.active:
		GrayDraw.tag(self, "思考链", Vector2(0, 44), 12, Color(0.7, 1, 0.78))
