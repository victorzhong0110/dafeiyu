class_name Colossus
extends StaticBody2D

var definition: EnemyDef
var bot_definition: EnemyDef
var hp := 1.0
var _down := false
var _spawn_cd := 1.1
var _flash := 0.0
var _shield_fx := 0.0
var harness: HarnessSlot

func _ready() -> void:
	if definition == null:
		push_error("Colossus 缺少数据")
		return
	add_to_group("colossus")
	collision_layer = Layers.STRUCTURE
	collision_mask = 0
	z_index = 2
	hp = definition.max_hp
	var shape := RectangleShape2D.new()
	shape.size = Vector2(150, 96)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	harness = HarnessSlot.new()
	harness.name = "HarnessSlot"
	add_child(harness)

func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_shield_fx = maxf(_shield_fx - delta, 0.0)
	if _down:
		queue_redraw()
		return
	_spawn_cd -= delta
	if _spawn_cd <= 0.0:
		_spawn_cd = GameState.spawn_interval()
		_spawn_batch()
	queue_redraw()

func absorb_shot() -> bool:
	return GameState.colossus_shielded()

func receive_hit(packet: DamagePacket) -> void:
	if _down or definition == null:
		return
	if GameState.colossus_shielded():
		_flash = 0.06
		if _shield_fx <= 0.0:
			_shield_fx = 0.45
			Floater.spawn(global_position + Vector2(0, -70), "保护", Color(0.62, 0.86, 1))
		queue_redraw()
		return
	hp = Combat.strike(global_position, hp, definition.armor, true, definition.faction, packet, null)
	_flash = 0.08
	if hp <= 0.0:
		hp = 0.0
		_down = true
		GameState.notify_colossus_paralyzed()
	queue_redraw()

func _spawn_batch() -> void:
	if bot_definition == null:
		return
	var alive := get_tree().get_nodes_in_group("grok_bot").size()
	var batch := GameState.battlefield.spawn_batch if GameState.battlefield != null else 1
	var cap := GameState.battlefield.max_bots if GameState.battlefield != null else 12
	for i in batch:
		if alive >= cap:
			return
		var bot := GrokBot.new()
		bot.definition = bot_definition
		get_tree().current_scene.add_child(bot)
		var angle := randf() * TAU
		bot.global_position = global_position + Vector2.from_angle(angle) * randf_range(120.0, 170.0)
		alive += 1

func _draw() -> void:
	var fill := Color(0.93, 0.46, 0.18)
	if _down:
		fill = Color(0.32, 0.3, 0.28)
	elif _flash > 0.0:
		fill = Color(1, 0.95, 0.85)
	draw_rect(Rect2(-75, -48, 150, 96), fill, true)
	if GameState.colossus_shielded():
		draw_arc(Vector2.ZERO, 92, 0, TAU, 32, Color(0.55, 0.85, 1, 0.85), 2.0, true)
		GrayDraw.tag(self, "保护中", Vector2(0, -64), 14, Color(0.7, 0.9, 1))
	elif definition != null:
		GrayDraw.bar(self, -62, 120, hp / definition.max_hp, Color(1, 0.55, 0.25))
	var title := "瘫痪" if _down else "Colossus"
	GrayDraw.tag(self, title, Vector2(0, 6), 16, Color(0.12, 0.08, 0.05))
