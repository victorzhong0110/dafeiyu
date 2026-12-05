class_name Shot
extends Node2D

var direction := Vector2.RIGHT
var speed := 700.0
var life := 0.8
var length := 12.0
var color := Color.WHITE
var packet: DamagePacket
var player_owned := true
var pierce_left := 0
var resolver: Callable = Callable()
var _exclude: Array[RID] = []

static func spawn(
	origin: Vector2,
	dir: Vector2,
	shot_speed: float,
	shot_life: float,
	shot_length: float,
	shot_color: Color,
	shot_packet: DamagePacket,
	pierce: int,
	from_player: bool,
	hit_resolver: Callable = Callable()
) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null or dir.length_squared() < 0.001:
		return
	var shot := Shot.new()
	shot.direction = dir.normalized()
	shot.speed = shot_speed
	shot.life = shot_life
	shot.length = shot_length
	shot.color = shot_color
	shot.packet = shot_packet
	shot.player_owned = from_player
	shot.pierce_left = pierce
	shot.resolver = hit_resolver
	shot.z_index = 7
	tree.current_scene.add_child(shot)
	shot.global_position = origin
	shot.rotation = shot.direction.angle()

func _physics_process(delta: float) -> void:
	var remain := speed * delta
	var guard := 0
	while remain > 0.5 and guard < 6 and is_inside_tree():
		guard += 1
		var space := get_world_2d().direct_space_state
		var dest := global_position + direction * remain
		var query := PhysicsRayQueryParameters2D.create(global_position, dest)
		query.collision_mask = _mask()
		query.exclude = _exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			global_position = dest
			break
		global_position = hit.position
		_exclude.append(hit.rid)
		if _impact(hit.collider):
			return
		global_position += direction * 4.0
		remain = maxf(0.0, remain - 4.0)
	life -= delta
	queue_redraw()
	if life <= 0.0:
		queue_free()

func _mask() -> int:
	if player_owned:
		return Layers.ENEMY | Layers.STRUCTURE | Layers.WORLD
	return Layers.PLAYER | Layers.WORLD

func _impact(body: Object) -> bool:
	if body == null or not body is Node:
		queue_free()
		return true
	var node := body as Node
	if node.is_in_group("world_wall") or not _can_hit(node):
		queue_free()
		return true
	if player_owned:
		var dealt := packet
		if resolver.is_valid():
			var resolved: Variant = resolver.call(node, packet)
			if resolved is DamagePacket:
				dealt = resolved
		node.receive_hit(dealt)
		if node.has_method("absorb_shot") and bool(node.absorb_shot()):
			queue_free()
			return true
		if pierce_left <= 0:
			queue_free()
			return true
		pierce_left -= 1
		return false
	node.hurt(packet.amount)
	queue_free()
	return true

func _can_hit(node: Node) -> bool:
	if player_owned:
		return node.has_method("receive_hit")
	return node.has_method("hurt")

func _draw() -> void:
	draw_rect(Rect2(-length, -1.6, length, 3.2), color)
