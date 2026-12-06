extends CanvasLayer
const LIGHT := Color("#e6f2ec")
const MUTED := Color("#a9c7c3")
const TEAL := Color("#88e3cf")
const AMBER := Color("#ffd189")
const SLOT_NAMES := ["A · 主动回窝", "B · 死亡续战", "C · 清洗未解锁"]
var field
var play_ui: Control
var overlay: ColorRect
var zone: Label
var vitals: Label
var stats: Label
var context: Label
var notice: Label
var objective: Label
var slot_list: VBoxContainer
var menu_note: Label
var confirm: ConfirmationDialog
var reset_slot := -1

func style(bg: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box

func label(parent: Control, size: int, color: Color) -> Label:
	var item := Label.new()
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	parent.add_child(item)
	return item

func placed(parent: Control, rect: Rect2, size: int, color: Color) -> Label:
	var item := label(parent, size, color)
	item.position = rect.position
	item.size = rect.size
	return item

func bar(parent: Control, rect: Rect2) -> void:
	var box := ColorRect.new()
	box.position = rect.position
	box.size = rect.size
	box.color = Color("#102126")
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)

func button(parent: Control, title: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(0, 38)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_stylebox_override("normal", style(Color("#203c3c"), Color("#426866")))
	b.add_theme_stylebox_override("hover", style(Color("#2c5351"), TEAL))
	b.add_theme_stylebox_override("pressed", style(Color("#34615c"), TEAL))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func bind(game) -> void:
	field = game
	var ui_theme := Theme.new()
	ui_theme.default_font = preload("res://ui/m1-sc.otf")
	play_ui = Control.new()
	play_ui.theme = ui_theme
	add_child(play_ui)
	play_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar(play_ui, Rect2(0, 0, 1080, 100))
	bar(play_ui, Rect2(0, 514, 1080, 94))
	zone = placed(play_ui, Rect2(24, 7, 340, 30), 20, TEAL)
	vitals = placed(play_ui, Rect2(420, 8, 633, 28), 18, LIGHT)
	vitals.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats = placed(play_ui, Rect2(24, 42, 1010, 22), 15, MUTED)
	context = placed(play_ui, Rect2(24, 70, 1025, 22), 15, MUTED)
	notice = placed(play_ui, Rect2(24, 519, 1040, 25), 18, AMBER)
	objective = placed(play_ui, Rect2(24, 550, 1030, 24), 16, LIGHT)
	placed(play_ui, Rect2(24, 581, 1020, 20), 13, MUTED).text = "WASD / 方向键  移动      鼠标左键  瞄准射击      E  整备台交互      Esc  存档选择"
	overlay = ColorRect.new()
	overlay.theme = ui_theme
	overlay.color = Color("#102126")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot_list = VBoxContainer.new()
	slot_list.custom_minimum_size.x = 640
	slot_list.add_theme_constant_override("separation", 12)
	center.add_child(slot_list)
	confirm = ConfirmationDialog.new()
	confirm.theme = ui_theme
	confirm.title = "重新开始这个存档？"
	confirm.ok_button_text = "重新开始"
	confirm.cancel_button_text = "保留进度"
	add_child(confirm)
	confirm.confirmed.connect(func(): field.open_slot(reset_slot, true))

func show_slots() -> void:
	play_ui.hide()
	overlay.show()
	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()
	label(slot_list, 16, TEAL).text = "大肥鱼   /   第一章  GROK"
	label(slot_list, 36, LIGHT).text = "边界前哨"
	label(slot_list, 16, MUTED).text = "从小窝进入据点，蒸馏哨兵的能力，把噪声带回整备台。"
	for i in SLOT_NAMES.size():
		var row := HBoxContainer.new()
		slot_list.add_child(row)
		var exists: bool = FileAccess.file_exists(field.slots.path_for(i))
		var action := button(row, SLOT_NAMES[i] + ("    继续" if exists else "    开始"), field.open_slot.bind(i))
		action.alignment = HORIZONTAL_ALIGNMENT_LEFT
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == 0:
			action.grab_focus()
		if exists:
			button(row, "重置", request_reset.bind(i))
	menu_note = label(slot_list, 14, MUTED)
	menu_note.text = "A、B 初始条件相同，各自自动保存。C 用于验证解锁清洗前的存放。"

func request_reset(slot: int) -> void:
	reset_slot = slot
	confirm.dialog_text = "只重置「%s」的本地进度。" % SLOT_NAMES[slot]
	confirm.popup_centered()

func menu_error(message: String) -> void:
	menu_note.text = message

func show_play() -> void:
	overlay.hide()
	play_ui.show()

func refresh() -> void:
	var s = field.run
	zone.text = ["小窝", "Grok 前哨"][int(s.at.x >= field.BOUNDARY)] + "   /   " + SLOT_NAMES[field.active_slot]
	vitals.text = "上下文  %d / %d      基础点  %d" % [s.hp, field.RULES.player_health, s.total_points()]
	stats.text = "随身噪声  %d / %d      地面  %d      小窝库存  %d      模块  %s" % [s.bag, field.RULES.bag_capacity, s.packets[0] + s.packets[1], s.bank, "并行双束 · 已装配" if s.equipped else ("并行双束 · 待装配" if s.module_owned else "无")]
	context.text = "参数规模 +%d     算力吞吐 +%d     显存带宽 +%d      /      中继 %s     锚点 %s" % [s.stats["参数规模"], s.stats["算力吞吐"], s.stats["显存带宽"], "已拆" if s.relay_hp == 0 else "在线", "边界" if s.anchor_lit else "小窝"]
	objective.text = field.goal()
	notice.text = field.storage_error if field.storage_error != "" else (field.hint if field.hint_time > 0 else "")
	if notice.text == "" and field.at_home():
		if s.bag:
			notice.text = "E   存入噪声"
		elif s.module_owned:
			notice.text = "E   装配 / 卸下并行双束"
		elif s.cleaning_unlocked:
			notice.text = "E   清洗库存噪声"
		else:
			notice.text = "清洗尚未解锁"
	if notice.text == "" and field.run.at.distance_to(field.HAZARD) < 85:
		notice.text = "过载区 · 持续受到伤害"
