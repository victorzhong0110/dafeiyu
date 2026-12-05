extends Node2D

## 第一章灰盒战场。内核系统留在 src/core，这一层只负责把 Grok 的三节点摆进房间。
## 第二章起另开场景，继续读 ContentCatalog 里的新数据。

var _player: PlayerFish
var _colossus: Colossus
var _boss: GrokBoss
var _nodes: Array[EngineeringNode] = []
var _residual_spawned := false

func _ready() -> void:
	var hud := Hud.new()
	add_child(hud)
	if not GameEvents.colossus_paralyzed.is_connected(_spawn_boss):
		GameEvents.colossus_paralyzed.connect(_spawn_boss)
	if not GameEvents.chapter_cleared.is_connected(_on_chapter_cleared):
		GameEvents.chapter_cleared.connect(_on_chapter_cleared)
	if not GameEvents.player_died.is_connected(_on_player_died):
		GameEvents.player_died.connect(_on_player_died)
	if not GameEvents.node_destroyed.is_connected(_on_node_destroyed):
		GameEvents.node_destroyed.connect(_on_node_destroyed)
	var started := GameState.start_run()
	if started:
		_spawn_arena()
	if _wants_smoke():
		var code := 1
		if started:
			code = SmokeCheck.new().run(self)
		print("SMOKE_OK" if code == 0 else "SMOKE_FAIL")
		get_tree().quit(code)

func _wants_smoke() -> bool:
	if OS.get_environment("DAFEIYU_SMOKE") == "1":
		return true
	var args := OS.get_cmdline_user_args()
	return args.has("--smoke") or args.has("smoke")

func _spawn_arena() -> void:
	_build_walls()
	_player = PlayerFish.new()
	add_child(_player)
	_player.global_position = GameState.battlefield.player_spawn
	_spawn_nodes()
	_colossus = Colossus.new()
	_colossus.definition = load(ContentCatalog.COLOSSUS) as EnemyDef
	_colossus.bot_definition = load(ContentCatalog.BOT) as EnemyDef
	add_child(_colossus)
	_colossus.global_position = GameState.battlefield.colossus_spawn
	add_child(SwarmDirector.new())
	queue_redraw()

func _spawn_nodes() -> void:
	for path in ContentCatalog.NODES:
		var definition := load(path) as EngineeringNodeDef
		if definition == null or GameState.battlefield == null:
			push_error("工程节点读取失败 %s" % path)
			continue
		var at := GameState.battlefield.power_spawn
		match definition.role:
			EngineeringNodeDef.Role.POWER:
				at = GameState.battlefield.power_spawn
			EngineeringNodeDef.Role.COOLING:
				at = GameState.battlefield.cooling_spawn
			EngineeringNodeDef.Role.SWITCH:
				at = GameState.battlefield.switch_spawn
			_:
				push_error("工程节点没有坐标")
		var site := EngineeringNode.new()
		site.definition = definition
		add_child(site)
		site.global_position = at
		_nodes.append(site)

func _build_walls() -> void:
	var size := GameState.battlefield.arena_size
	var half := size * 0.5
	var thickness := 72.0
	_add_wall(Rect2(-half.x - thickness, -half.y - thickness, size.x + thickness * 2.0, thickness))
	_add_wall(Rect2(-half.x - thickness, half.y, size.x + thickness * 2.0, thickness))
	_add_wall(Rect2(-half.x - thickness, -half.y, thickness, size.y))
	_add_wall(Rect2(half.x, -half.y, thickness, size.y))

func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.add_to_group("world_wall")
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = rect.position + rect.size * 0.5
	body.add_child(collision)
	add_child(body)

func _spawn_boss() -> void:
	if _boss != null or GameState.battlefield == null:
		return
	_boss = GrokBoss.new()
	_boss.definition = load(ContentCatalog.BOSS) as EnemyDef
	add_child(_boss)
	_boss.global_position = GameState.battlefield.boss_spawn
	_boss.activate()

func _on_chapter_cleared(_next_chapter_id: String) -> void:
	if _residual_spawned or _colossus == null or _colossus.bot_definition == null:
		return
	_residual_spawned = true
	var count := maxi(GameState.battlefield.residual_bots, 0)
	var origin := Vector2.ZERO
	if _player != null:
		origin = _player.global_position
	for i in count:
		var bot := GrokBot.new()
		bot.definition = _colossus.bot_definition
		add_child(bot)
		var angle := TAU * float(i) / float(maxi(count, 1))
		bot.global_position = origin + Vector2.from_angle(angle) * 280.0

func _on_player_died() -> void:
	if CotOrchestrator.open or CotOrchestrator.running:
		CotOrchestrator.reset()
	GameEvents.banner.emit("上下文溢出 · R 重开")

func _on_node_destroyed(_role: EngineeringNodeDef.Role) -> void:
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_TAB:
			CotOrchestrator.toggle()
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			if CotOrchestrator.open:
				CotOrchestrator.release()
				get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			if CotOrchestrator.open:
				CotOrchestrator.cancel()
				get_viewport().set_input_as_handled()
		KEY_BACKSPACE:
			if CotOrchestrator.open:
				CotOrchestrator.pop()
				get_viewport().set_input_as_handled()
		KEY_C:
			GameState.active_clean()
		KEY_F:
			GameState.try_mount_next()
		KEY_G:
			GameState.unmount_last()
		KEY_Q:
			if _player != null and _player.weapon != null:
				_player.weapon.cycle()
		KEY_1, KEY_2, KEY_3:
			if _player != null and _player.weapon != null:
				_player.weapon.select_index(int(key.physical_keycode) - int(KEY_1))
		KEY_R:
			get_tree().reload_current_scene()
			get_viewport().set_input_as_handled()
		KEY_F1:
			GameState.toggle_cot_debug()
		KEY_F2:
			GameState.toggle_mode()
		KEY_F3:
			GameState.grant_debug_noise()
		_:
			pass

func _draw() -> void:
	if GameState.battlefield == null:
		return
	var size := GameState.battlefield.arena_size
	var rect := Rect2(-size * 0.5, size)
	draw_rect(rect, Color(0.1, 0.11, 0.14), true)
	var grid := 80.0
	var x := rect.position.x
	while x <= rect.end.x:
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(1, 1, 1, 0.04), 1.0)
		x += grid
	var y := rect.position.y
	while y <= rect.end.y:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(1, 1, 1, 0.04), 1.0)
		y += grid
	draw_rect(rect, Color(0.4, 0.46, 0.52), false, 3.0)
	if _colossus == null:
		return
	for site in _nodes:
		if site == null or site.definition == null:
			continue
		var color := site.definition.color
		color.a = 0.15 if site.destroyed else 0.7
		draw_line(to_local(_colossus.global_position), to_local(site.global_position), color, 2.0)
