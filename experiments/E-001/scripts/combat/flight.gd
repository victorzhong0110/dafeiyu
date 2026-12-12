extends Node2D
const Projectile = preload("res://scripts/combat/projectile.gd")
signal impact(id: String, bubble: Projectile, point: Vector2)

func launch(origin: Vector2, facing: Vector2, spec: Dictionary) -> void:
	var bubble := Projectile.new()
	bubble.configure(origin, facing, spec)
	add_child(bubble)

func clear() -> void:
	for bubble in get_children():
		bubble.finished = true
		bubble.queue_free()

func tick(delta: float, targets: Array, player: Vector2) -> void:
	var avatar := [{"id":"player", "at":player, "radius":13.0}]
	for bubble in get_children():
		bubble.advance(delta, avatar if bubble.hostile else targets, impact.emit)
		if bubble.finished:
			bubble.queue_free()
