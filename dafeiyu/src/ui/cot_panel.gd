class_name CotPanel
extends PanelContainer

var _slots: Label
var _hint: Label
var _list: GridContainer

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(560, 360)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.11, 0.94)
	style.border_color = Color(0.45, 0.82, 0.58)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel", style)
	var theme := Theme.new()
	if UiFont.font != null:
		theme.default_font = UiFont.font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", Color(0.92, 0.95, 0.9))
	theme.set_color("font_color", "Button", Color(0.95, 0.96, 0.93))
	self.theme = theme
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := Label.new()
	title.text = "思考链编排"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	_slots = Label.new()
	_slots.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_slots)
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.modulate = Color(0.75, 0.8, 0.74)
	box.add_child(_hint)
	_list = GridContainer.new()
	_list.columns = 2
	_list.add_theme_constant_override("h_separation", 8)
	_list.add_theme_constant_override("v_separation", 6)
	box.add_child(_list)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	box.add_child(actions)
	actions.add_child(_action("清空", CotOrchestrator.clear_queue))
	actions.add_child(_action("释放", CotOrchestrator.release))
	actions.add_child(_action("取消", CotOrchestrator.cancel))

func rebuild() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		child.queue_free()
	var limit := GameState.cot_slot_count()
	var names: PackedStringArray = []
	for i in CotOrchestrator.queue.size():
		var inst := CotOrchestrator.queue[i]
		var label := "空权重"
		if inst.definition != null:
			label = inst.definition.display_name
		names.append("%d. %s" % [i + 1, label])
	if names.is_empty():
		_slots.text = "队列 0 / %d · 按顺序点选下面的权重" % limit
	else:
		_slots.text = "队列 %d / %d · %s" % [names.size(), limit, "  ".join(names)]
	_hint.text = "释放后按队列依次生效，期间保持思考链激活：对 Grok 破甲、增伤，并加快清洗。Enter 释放，Esc 取消，Backspace 撤回。"
	for inst in GameState.weights:
		if inst.definition == null or inst.mounted:
			continue
		var button := Button.new()
		var prefix := "已排入 · " if CotOrchestrator.queued(inst.uid) else ""
		button.text = prefix + inst.definition.display_name
		button.tooltip_text = inst.definition.blurb
		button.custom_minimum_size = Vector2(250, 36)
		button.pressed.connect(_enqueue.bind(inst.uid))
		_list.add_child(button)
	if _list.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "没有空闲权重。先清洗噪声，或用 G 卸下武器上的权重。"
		_list.add_child(empty)

func _enqueue(uid: int) -> void:
	CotOrchestrator.enqueue_uid(uid)
	rebuild()

func _action(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(88, 34)
	button.pressed.connect(func() -> void:
		callback.call()
		rebuild()
	)
	return button
