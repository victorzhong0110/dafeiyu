class_name GrayDraw
extends RefCounted

static func ellipse(radius_x: float, radius_y: float, sides: int = 12) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.resize(sides)
	for i in sides:
		var angle := TAU * float(i) / float(sides)
		points[i] = Vector2(cos(angle) * radius_x, sin(angle) * radius_y)
	return points

static func tag(canvas: CanvasItem, text: String, at: Vector2, size: int, color: Color) -> void:
	var font := UiFont.font
	if font == null or text == "":
		return
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var origin := at + Vector2(-width * 0.5, 0)
	canvas.draw_string(font, origin + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.75))
	canvas.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func bar(canvas: CanvasItem, center_y: float, width: float, ratio: float, fill: Color) -> void:
	var x := -width * 0.5
	canvas.draw_rect(Rect2(x, center_y, width, 4), Color(0, 0, 0, 0.7), true)
	canvas.draw_rect(Rect2(x, center_y, width * clampf(ratio, 0.0, 1.0), 4), fill, true)
