class_name NoisePickup
extends Area2D

var amount := 1
var _taken := false

static func spawn(at: Vector2, drop: int) -> void:
	if drop <= 0:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var pickup := NoisePickup.new()
	pickup.amount = drop
	pickup.z_index = 3
	tree.current_scene.add_child(pickup)
	pickup.global_position = at

func _ready() -> void:
	collision_layer = Layers.PICKUP
	collision_mask = Layers.PLAYER
	monitoring = true
	monitorable = false
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body)

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		queue_redraw()
		return
	var to := player.global_position - global_position
	var distance := to.length()
	if distance < 20.0:
		_collect()
		return
	if distance < 78.0:
		global_position += to.normalized() * 240.0 * delta
	queue_redraw()

func _on_body(body: Node) -> void:
	if body.is_in_group("player"):
		_collect()

func _collect() -> void:
	if _taken:
		return
	_taken = true
	GameState.add_noise(amount)
	queue_free()

func _draw() -> void:
	var wobble := sin(float(Time.get_ticks_msec()) / 180.0 + global_position.x * 0.01) * 2.0
	draw_rect(Rect2(-7, -7 + wobble, 14, 14), Color(0.62, 0.38, 0.16), true)
	draw_rect(Rect2(-7, -7 + wobble, 14, 14), Color(0.95, 0.72, 0.35), false, 1.5)
