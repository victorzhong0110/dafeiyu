class_name BeamTracer
extends Node2D

var a := Vector2.ZERO
var b := Vector2.ZERO
var color := Color(0.55, 0.95, 1)
var life := 0.08

static func spawn(from: Vector2, to: Vector2, line_color: Color) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var tracer := BeamTracer.new()
	tracer.a = from
	tracer.b = to
	tracer.color = line_color
	tracer.z_index = 7
	tree.current_scene.add_child(tracer)

func _process(delta: float) -> void:
	life -= delta
	queue_redraw()
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	draw_line(to_local(a), to_local(b), color, 3.0)
	draw_line(to_local(a), to_local(b), Color(1, 1, 1, 0.85), 1.0)
