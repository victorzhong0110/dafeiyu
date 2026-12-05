class_name Hud
extends CanvasLayer

var _head: Label
var _mid: Label
var _tail: Label
var _right: Label
var _hp: ProgressBar
var _clean: ProgressBar
var _hint: Label
var _banner: Label
var _death: Label
var _dimmer: ColorRect
var _panel: CotPanel
var _banner_life := 0.0
var _last_usec := 0
var _signature := ""

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_dimmer = ColorRect.new()
	_dimmer.color = Color(0, 0, 0, 0.38)
	_dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_dimmer.visible = false
	root.add_child(_dimmer)
	var column := VBoxContainer.new()
	column.position = Vector2(18, 14)
	column.custom_minimum_size = Vector2(360, 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	root.add_child(column)
	_head = _label(15)
	_hp = _bar(Color(0.32, 0.86, 0.48))
	_mid = _label(15)
	_clean = _bar(Color(0.93, 0.72, 0.28))
	_tail = _label(15)
	column.add_child(_head)
	column.add_child(_hp)
	column.add_child(_mid)
	column.add_child(_clean)
	column.add_child(_tail)
	_right = _label(15)
	_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_right.offset_left = -360
	_right.offset_right = -16
	_right.offset_top = 14
	_right.offset_bottom = 320
	_right.custom_minimum_size = Vector2(340, 280)
	root.add_child(_right)
	_hint = _label(13)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_left = 16
	_hint.offset_right = -16
	_hint.offset_top = -58
	_hint.offset_bottom = -8
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(0.78, 0.82, 0.76)
	root.add_child(_hint)
	_banner = _label(22)
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -420
	_banner.offset_right = 420
	_banner.offset_top = 8
	_banner.offset_bottom = 52
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	root.add_child(_banner)
	_death = _label(28)
	_death.set_anchors_preset(Control.PRESET_CENTER)
	_death.offset_left = -220
	_death.offset_right = 220
	_death.offset_top = -20
	_death.offset_bottom = 20
	_death.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death.text = "上下文溢出"
	_death.visible = false
	root.add_child(_death)
	_panel = CotPanel.new()
	_panel.visible = false
	root.add_child(_panel)
	GameEvents.banner.connect(_show_banner)
	GameEvents.cot_state_changed.connect(_on_cot)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var unscaled := 0.0
	if _last_usec != 0:
		unscaled = clampf(float(now - _last_usec) / 1000000.0, 0.0, 0.1)
	_last_usec = now
	if _banner_life > 0.0:
		_banner_life = maxf(_banner_life - unscaled, 0.0)
	_banner.visible = _banner_life > 0.0
	_banner.modulate.a = clampf(_banner_life / 0.35, 0.0, 1.0)
	_refresh()

func _show_banner(text: String) -> void:
	_banner.text = text
	_banner_life = 2.6

func _on_cot() -> void:
	_signature = ""

func _refresh() -> void:
	var stats := AffixSystem.persistent()
	var weapon_name := "蒸馏枪"
	var loadout_name := "局外改装"
	var attack_name := "—"
	if GameState.loadout != null:
		loadout_name = GameState.loadout.display_name
		if GameState.loadout.weapon != null:
			weapon_name = GameState.loadout.weapon.weapon_name
	var player := get_tree().get_first_node_in_group("player") as PlayerFish
	if player != null and player.weapon != null and player.weapon.current_profile() != null:
		attack_name = player.weapon.current_profile().display_name
	var cot_line := "思考链 未解锁"
	if CotOrchestrator.running:
		cot_line = "思考链 释放中 · %s" % CotOrchestrator.step_name
	elif CotOrchestrator.open:
		cot_line = "思考链 半暂停"
	elif GameState.cot_unlocked:
		cot_line = "思考链 已解锁 · Tab"
	var mounted := 0
	var weight_names: PackedStringArray = []
	for inst in GameState.weights:
		if inst.definition == null:
			continue
		if inst.mounted:
			mounted += 1
			weight_names.append("【挂】" + inst.definition.display_name)
		else:
			weight_names.append(inst.definition.display_name)
	var weight_line := "无"
	if not weight_names.is_empty():
		weight_line = "、".join(weight_names)
	_head.text = "%s · %s\n上下文 %.0f / %.0f" % [
		weapon_name, loadout_name, GameState.hp, GameState.max_hp,
	]
	_mid.text = "噪声 %.1f · 提纯 %.0f%% · %.2f/秒" % [
		GameState.noise, GameState.clean_ratio() * 100.0, GameState.clean_speed(),
	]
	_tail.text = "\n".join([
		"权重 %d · 武器槽 %d/%d" % [GameState.weights.size(), mounted, GameState.weapon_slot_count()],
		weight_line,
		"攻击 %s" % attack_name,
		"吞吐 %.2f · 精度 %.2f · 带宽 %.2f" % [stats.throughput, stats.quant_precision, stats.memory_bandwidth],
		GameMode.label(GameState.mode),
		_hook_line(),
		cot_line,
	])
	_hp.max_value = maxf(GameState.max_hp, 1.0)
	_hp.value = GameState.hp
	_clean.max_value = 1.0
	_clean.value = GameState.clean_ratio()
	_right.text = _objective()
	_hint.text = "WASD 移动 · 鼠标瞄准，左键射击 · Q / 1 2 3 切换攻击 · C 清洗 · F 挂载 · G 卸下 · Tab 思考链 · R 重开 · F1 解锁思考链 · F2 模式钩子 · F3 注入噪声"
	_death.visible = GameState.hp <= 0.0
	var open := CotOrchestrator.open
	_dimmer.visible = open
	_panel.visible = open
	if open:
		var signature := _cot_signature()
		if signature != _signature:
			_signature = signature
			_panel.rebuild()
		var view := get_viewport().get_visible_rect().size
		_panel.position = (view - _panel.size) * 0.5
		_panel.position.y = maxf(_panel.position.y, 70)

func _objective() -> String:
	var lines: PackedStringArray = []
	if GameState.chapter != null:
		lines.append(GameState.chapter.display_name)
	else:
		lines.append("第一章 · Grok")
	for node in get_tree().get_nodes_in_group("engineering_node"):
		var site := node as EngineeringNode
		if site == null or site.definition == null:
			continue
		var state := "已瓦解" if site.destroyed else "运作"
		var extra := ""
		match site.definition.role:
			EngineeringNodeDef.Role.POWER:
				extra = "产怪与火力下降" if site.destroyed else "满负荷"
			EngineeringNodeDef.Role.COOLING:
				extra = "过热降频开启" if site.destroyed else "热量受控"
			EngineeringNodeDef.Role.SWITCH:
				extra = "怪海散乱" if site.destroyed else "协同包抄"
			_:
				extra = ""
		lines.append("%s  %s · %s" % [site.definition.display_name, state, extra])
	var shield := "护盾解除" if not GameState.colossus_shielded() else "三节点保护"
	var spawn := "已停产" if GameState.colossus_paralyzed else "产怪中"
	lines.append("Colossus  %s · %s" % [shield, spawn])
	var boss := "未接入"
	if GameState.boss_defeated:
		boss = "已击败"
	elif GameState.boss_active:
		boss = "交战中"
	lines.append("Grok  %s" % boss)
	lines.append("场上 Bot  %d" % get_tree().get_nodes_in_group("grok_bot").size())
	return "\n".join(lines)

func _hook_line() -> String:
	var endless := GameState.mode == GameMode.Id.ENDLESS
	var harness := "可装配" if endless else "主线锁定"
	var plugins := "可装配" if endless else "主线锁定"
	var compress := "主线锁定"
	if endless:
		compress = "已注册" if ContextCompression.handler.is_valid() else "钩子待命"
	return "Harness %s · dsh %s · 上下文压缩 %s" % [harness, plugins, compress]

func _cot_signature() -> String:
	var parts: PackedStringArray = []
	parts.append(str(GameState.cot_slot_count()))
	for inst in CotOrchestrator.queue:
		parts.append("q%d" % inst.uid)
	for inst in GameState.weights:
		parts.append("%s:%s" % [inst.uid, inst.mounted])
	return "|".join(parts)

func _label(size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if UiFont.font != null:
		label.add_theme_font_override("font", UiFont.font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.93, 0.95, 0.9))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	return label

func _bar(fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(240, 12)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.22, 0.24, 0.28)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	return bar
