class_name SwarmDirector
extends Node2D

var _volley := 0.6
var _spin := 0.0

func _ready() -> void:
	z_index = 1

func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or GameState.battlefield == null:
		return
	var bots: Array[GrokBot] = []
	for node in get_tree().get_nodes_in_group("grok_bot"):
		var bot := node as GrokBot
		if bot != null and bot.is_alive():
			bots.append(bot)
	if not GameState.is_node_up(EngineeringNodeDef.Role.SWITCH):
		for bot in bots:
			bot.set_chaos()
		queue_redraw()
		return
	_spin += delta * 0.55
	_volley -= delta
	var fire := false
	if _volley <= 0.0:
		_volley = GameState.battlefield.volley_interval * GameState.attack_interval_scale()
		fire = true
	var count := bots.size()
	for i in count:
		var angle := _spin + TAU * float(i) / float(maxi(count, 1))
		var point := player.global_position + Vector2.from_angle(angle) * GameState.battlefield.flank_radius
		bots[i].set_coordinated(point)
		if fire:
			bots[i].request_volley()
	queue_redraw()

func _draw() -> void:
	if GameState.battlefield == null or not GameState.is_node_up(EngineeringNodeDef.Role.SWITCH):
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	draw_arc(to_local(player.global_position), GameState.battlefield.flank_radius, 0, TAU, 48, Color(0.72, 0.48, 0.95, 0.45), 1.5, true)
