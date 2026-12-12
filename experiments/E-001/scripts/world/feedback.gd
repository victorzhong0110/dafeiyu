extends Node2D
const FONT = preload("res://ui/m1-sc.otf")
var items: Array[Dictionary] = []

func add(point: Vector2, message: String, color: Color) -> void:
	items.append({"at":point, "message":message, "color":color, "age":0.0})
	queue_redraw()

func tick(delta: float) -> void:
	for i in range(items.size()-1, -1, -1):
		items[i].age += delta
		if items[i].age >= 0.92:
			items.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for item in items:
		var age: float = item.age
		var c := Color(item.color, minf(1.0, (0.92-age)*3.0))
		if age < 0.20:
			draw_arc(item.at, 13+age*90, 0, TAU, 28, c, 3, true)
		draw_string(FONT, item.at + Vector2(-18,-20-age*42), item.message, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
