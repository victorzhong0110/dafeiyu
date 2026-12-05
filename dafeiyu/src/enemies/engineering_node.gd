class_name EngineeringNode
extends StaticBody2D

var definition: EngineeringNodeDef
var hp := 1.0
var destroyed := false
var _shape: CollisionShape2D
var _flash := 0.0

func _ready() -> void:
	if definition == null:
		push_error("工程节点缺少数据")
		return
	add_to_group("engineering_node")
	collision_layer = Layers.STRUCTURE
	collision_mask = 0
	z_index = 2
	hp = definition.max_hp
	var shape := RectangleShape2D.new()
	shape.size = Vector2(84, 84)
	_shape = CollisionShape2D.new()
	_shape.shape = shape
	add_child(_shape)

func _process(delta: float) -> void:
	if _flash <= 0.0:
		return
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()

func receive_hit(packet: DamagePacket) -> void:
	if destroyed or definition == null:
		return
	hp = Combat.strike(global_position, hp, definition.armor, true, "facility", packet, null)
	_flash = 0.08
	if hp <= 0.0:
		hp = 0.0
		destroyed = true
		collision_layer = 0
		if _shape != null:
			_shape.disabled = true
		GameState.set_node_down(definition.role)
		var line := definition.effect_line
		if GameState.all_nodes_down():
			line += " · 护盾解除"
		GameEvents.banner.emit(line)
		Floater.spawn(global_position + Vector2(0, -48), "瓦解", definition.color)
	queue_redraw()

func _draw() -> void:
	if definition == null:
		return
	var fill := definition.color
	if destroyed:
		fill = Color(0.25, 0.26, 0.28)
	elif _flash > 0.0:
		fill = Color.WHITE
	draw_rect(Rect2(-42, -42, 84, 84), fill, true)
	if not destroyed:
		draw_rect(Rect2(-42, -42, 84, 84), Color(1, 1, 1, 0.35), false, 2.0)
		GrayDraw.bar(self, -50, 76, hp / definition.max_hp, fill.lightened(0.2))
		GrayDraw.tag(self, definition.mark, Vector2(0, 6), 22, Color(0.08, 0.08, 0.08))
		GrayDraw.tag(self, definition.display_name, Vector2(0, 62), 14, Color.WHITE)
	else:
		GrayDraw.tag(self, "已瓦解", Vector2(0, 4), 14, Color(0.75, 0.75, 0.75))
