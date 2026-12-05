class_name GrokBot
extends CharacterBody2D

var definition: EnemyDef
var hp := 1.0
var harness: HarnessSlot
var status: StatusHost
var heat: HeatSink
var _chaos := true
var _order := Vector2.ZERO
var _wander := Vector2.ZERO
var _wander_wait := 0.0
var _shot_cd := 0.4
var _volley := false
var _flash := 0.0

func _ready() -> void:
	if definition == null:
		push_error("Grok Bot 缺少数据")
		queue_free()
		return
	add_to_group("enemy")
	add_to_group("grok_bot")
	add_to_group("grok")
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD | Layers.STRUCTURE
	z_index = 4
	hp = definition.max_hp
	var shape := CircleShape2D.new()
	shape.radius = definition.body_radius
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	status = StatusHost.new()
	status.name = "StatusHost"
	heat = HeatSink.new()
	heat.name = "HeatSink"
	harness = HarnessSlot.new()
	harness.name = "HarnessSlot"
	add_child(status)
	add_child(heat)
	add_child(harness)
	heat.bind(status)
	_shot_cd = randf_range(0.2, 0.8)

func is_alive() -> bool:
	return hp > 0.0

func body_radius() -> float:
	if definition == null:
		return 14.0
	return definition.body_radius

func touch_damage() -> float:
	if definition == null or not heat.can_attack():
		return 0.0
	return definition.touch_damage * harness.damage_multiplier()

func set_coordinated(point: Vector2) -> void:
	_chaos = false
	_order = point

func set_chaos() -> void:
	_chaos = true

func request_volley() -> void:
	_volley = true

func _physics_process(delta: float) -> void:
	if hp <= 0.0 or definition == null:
		return
	_flash = maxf(_flash - delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var stalled := not heat.can_attack()
	var dest := _destination(delta, player.global_position)
	var speed := definition.move_speed * harness.move_multiplier()
	if stalled:
		speed *= 0.38
	var to_dest := dest - global_position
	if to_dest.length() > 14.0:
		velocity = to_dest.normalized() * speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	var distance := global_position.distance_to(player.global_position)
	heat.notify_combat(delta, distance <= definition.shot_range and heat.can_attack())
	if heat.can_attack():
		_try_shot(delta, player.global_position, distance)
	else:
		_volley = false
	queue_redraw()

func _destination(delta: float, player_pos: Vector2) -> Vector2:
	if not _chaos:
		return _order
	_wander_wait -= delta
	if _wander_wait <= 0.0:
		_wander_wait = randf_range(0.45, 1.2)
		var jitter := Vector2(randf_range(-280, 280), randf_range(-280, 280))
		var weak := (player_pos - global_position).limit_length(60.0)
		_wander = _clamp_arena(global_position + jitter + weak)
	return _wander

func _try_shot(delta: float, player_pos: Vector2, distance: float) -> void:
	var scale := GameState.attack_interval_scale()
	_shot_cd -= delta
	if _chaos:
		if _shot_cd > 0.0 or distance > definition.shot_range:
			return
		_shot_cd = definition.shot_interval * scale * randf_range(0.8, 1.35)
		_fire(player_pos)
		return
	if not _volley:
		return
	_volley = false
	if distance > definition.shot_range or _shot_cd > 0.0:
		return
	_shot_cd = definition.shot_interval * scale * 0.35
	_fire(player_pos)

func _fire(target: Vector2) -> void:
	var dir := target - global_position
	if dir.length_squared() < 1.0:
		return
	var packet := DamagePacket.new()
	packet.amount = definition.shot_damage * harness.damage_multiplier()
	packet.from_player = false
	Shot.spawn(
		global_position + dir.normalized() * (definition.body_radius + 6.0),
		dir,
		definition.shot_speed,
		1.3,
		10.0,
		Color(1, 0.38, 0.32),
		packet,
		0,
		false
	)

func receive_hit(packet: DamagePacket) -> void:
	if hp <= 0.0 or definition == null:
		return
	hp = Combat.strike(global_position, hp, definition.armor, false, definition.faction, packet, heat)
	_flash = 0.08
	if hp <= 0.0:
		_die()
	else:
		queue_redraw()

func _die() -> void:
	NoisePickup.spawn(global_position, definition.noise_drop)
	queue_free()

func _clamp_arena(point: Vector2) -> Vector2:
	if GameState.battlefield == null:
		return point
	var half := GameState.battlefield.arena_size * 0.5 - Vector2(70, 70)
	return Vector2(clampf(point.x, -half.x, half.x), clampf(point.y, -half.y, half.y))

func _draw() -> void:
	var fill := Color(0.9, 0.3, 0.26)
	if heat != null and not heat.can_attack():
		fill = Color(0.45, 0.72, 0.98)
	if _flash > 0.0:
		fill = Color.WHITE
	draw_rect(Rect2(-14, -14, 28, 28), fill, true)
	var max_hp := definition.max_hp if definition != null else 1.0
	GrayDraw.bar(self, -24, 30, hp / max_hp, Color(0.95, 0.32, 0.28))
	if heat != null and not GameState.is_node_up(EngineeringNodeDef.Role.COOLING) and heat.ratio() > 0.02:
		GrayDraw.bar(self, -18, 30, heat.ratio(), Color(0.95, 0.72, 0.28))
	var label := "过热" if heat != null and not heat.can_attack() else "Bot"
	GrayDraw.tag(self, label, Vector2(0, -34), 12, Color(1, 0.9, 0.86))
