class_name GrokBoss
extends CharacterBody2D

var definition: EnemyDef
var hp := 1.0
var active := false
var harness: HarnessSlot
var status: StatusHost
var heat: HeatSink
var _shot_cd := 0.8
var _dash := 0.0
var _dash_cd := 1.6
var _phase2 := false
var _flash := 0.0
var _shape: CollisionShape2D

func _ready() -> void:
	if definition == null:
		push_error("Grok Boss 缺少数据")
		return
	add_to_group("enemy")
	add_to_group("grok")
	add_to_group("boss")
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD | Layers.STRUCTURE
	z_index = 5
	hp = definition.max_hp
	visible = false
	set_physics_process(false)
	var shape := CircleShape2D.new()
	shape.radius = definition.body_radius
	_shape = CollisionShape2D.new()
	_shape.shape = shape
	_shape.disabled = true
	add_child(_shape)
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

func body_radius() -> float:
	if definition == null:
		return 32.0
	return definition.body_radius

func touch_damage() -> float:
	if not active or definition == null or not heat.can_attack():
		return 0.0
	return definition.touch_damage * harness.damage_multiplier()

func activate() -> void:
	if active or definition == null:
		return
	active = true
	visible = true
	set_physics_process(true)
	if _shape != null:
		_shape.disabled = false
	GameState.notify_boss_activated()
	GameEvents.banner.emit("Grok 本体接入")

func _physics_process(delta: float) -> void:
	if not active or hp <= 0.0 or definition == null:
		return
	_flash = maxf(_flash - delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_update_phase()
	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var speed := definition.move_speed * (1.28 if _phase2 else 1.0) * harness.move_multiplier()
	_dash_cd -= delta
	if _phase2 and _dash <= 0.0 and _dash_cd <= 0.0 and distance > 50.0:
		_dash = 0.2
		_dash_cd = 2.6
	var direction := Vector2.ZERO
	if distance > 1.0:
		var tangent := to_player.normalized().rotated(PI * 0.5)
		direction = (to_player.normalized() * 0.42 + tangent).normalized()
	if _dash > 0.0:
		_dash -= delta
		direction = to_player.normalized()
		speed *= 3.0
	velocity = direction * speed
	move_and_slide()
	heat.notify_combat(delta, distance <= definition.shot_range and heat.can_attack())
	if heat.can_attack():
		_shoot(delta, player.global_position)
	queue_redraw()

func _update_phase() -> void:
	if _phase2 or hp > definition.max_hp * 0.5:
		return
	_phase2 = true
	GameEvents.banner.emit("Grok 进入过载阶段")
	Floater.spawn(global_position, "过载", Color(1, 0.45, 0.7))

func _shoot(delta: float, target: Vector2) -> void:
	_shot_cd -= delta
	if _shot_cd > 0.0:
		return
	var scale := GameState.attack_interval_scale()
	_shot_cd = (0.58 if _phase2 else 0.95) * scale
	_emit(target, 0.0)
	if _phase2:
		_emit(target, 0.28)
		_emit(target, -0.28)

func _emit(target: Vector2, angle: float) -> void:
	var dir := (target - global_position).rotated(angle)
	if dir.length_squared() < 1.0:
		return
	var packet := DamagePacket.new()
	packet.amount = definition.shot_damage * harness.damage_multiplier()
	packet.from_player = false
	Shot.spawn(
		global_position + dir.normalized() * (definition.body_radius + 8.0),
		dir,
		definition.shot_speed,
		1.45,
		12.0,
		Color(1, 0.25, 0.55),
		packet,
		0,
		false
	)

func receive_hit(packet: DamagePacket) -> void:
	if not active or hp <= 0.0 or definition == null:
		return
	hp = Combat.strike(global_position, hp, definition.armor, false, definition.faction, packet, heat)
	_flash = 0.08
	if hp <= 0.0:
		_die()
	else:
		queue_redraw()

func _die() -> void:
	hp = 0.0
	active = false
	collision_layer = 0
	if _shape != null:
		_shape.disabled = true
	set_physics_process(false)
	GameState.notify_boss_defeated()
	queue_redraw()

func _draw() -> void:
	if not visible or definition == null:
		return
	var fill := Color(0.86, 0.18, 0.48)
	if hp <= 0.0:
		fill = Color(0.28, 0.2, 0.24)
	elif _flash > 0.0:
		fill = Color.WHITE
	draw_colored_polygon(GrayDraw.ellipse(definition.body_radius, definition.body_radius * 0.86, 6), fill)
	if _phase2 and hp > 0.0:
		draw_arc(Vector2.ZERO, definition.body_radius + 8.0, 0, TAU, 18, Color(1, 0.55, 0.75, 0.8), 2.0, true)
	if hp > 0.0:
		GrayDraw.bar(self, -definition.body_radius - 16.0, 70, hp / definition.max_hp, Color(1, 0.35, 0.55))
	var label := "Grok" if hp > 0.0 else "离线"
	GrayDraw.tag(self, label, Vector2(0, 5), 16, Color.WHITE)
