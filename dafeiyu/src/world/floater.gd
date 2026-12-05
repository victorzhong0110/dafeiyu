class_name Floater
extends Node2D

var text := ""
var color := Color(1, 0.95, 0.75)
var life := 0.7

static func spawn(at: Vector2, next_text: String, next_color: Color = Color(1, 0.95, 0.75)) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null or next_text == "":
		return
	var node := Floater.new()
	node.text = next_text
	node.color = next_color
	node.z_index = 8
	tree.current_scene.add_child(node)
	node.global_position = at

func _process(delta: float) -> void:
	position.y -= 32.0 * delta
	life -= delta
	queue_redraw()
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	var faded := color
	faded.a = clampf(life / 0.7, 0.0, 1.0)
	GrayDraw.tag(self, text, Vector2.ZERO, 14, faded)
