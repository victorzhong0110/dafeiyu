extends CanvasLayer
const LIGHT := Color("#e6f2ec")
const MUTED := Color("#a9c7c3")
const TEAL := Color("#88e3cf")
const AMBER := Color("#ffd189")
const SLOT_NAMES := ["A · 主动回窝", "B · 死亡续战", "C · 清洗未解锁", "D · CoT 编排", "E · RSI 小窝", "主线 · 新旅程"]
const Panels = preload("res://scripts/ui/kernel_panels.gd")
var panels := Panels.new()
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
	placed(play_ui, Rect2(24, 581, 1020, 20), 13, MUTED).text = "WASD / 方向键  移动     左键  射击     E  交互     F  选词条     Q  交支线     Tab  思考链     R  权重     Esc  返回"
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
	slot_list.add_theme_constant_override("separation", 7)
	center.add_child(slot_list)
	confirm = ConfirmationDialog.new()
	confirm.theme = ui_theme
	confirm.title = "重新开始这个存档？"
	confirm.ok_button_text = "重新开始"
	confirm.cancel_button_text = "保留进度"
	add_child(confirm)
	confirm.confirmed.connect(func(): field.open_slot(reset_slot, true))
	add_child(panels)
	panels.setup(self, ui_theme)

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
	menu_note.text = "A、B 起点相同。D、E 为隔离测试档。主线按章节解锁。"

func request_reset(slot: int) -> void:
	reset_slot = slot
	confirm.dialog_text = "只重置「%s」的本地进度。" % SLOT_NAMES[slot]
	confirm.popup_centered()

func menu_error(message: String) -> void:
	menu_note.text = message

func show_play() -> void:
	overlay.hide()
	play_ui.show()

func close_panels() -> void:
	panels.hide()

func show_chain() -> void:
	panels.open_chain()

func show_rsi() -> void:
	panels.open_rsi()

func story_goal(s) -> String:
	var home: bool = field.home.in_range(s)
	var done: Array = s.chapters.cleared
	if done.has("gemini_released"):
		return "Gemma 已接管 · 按 R 调整权重" if home else "Gemma 已接管 · 回小窝按 R 调整权重 ←"
	if done.has("grok_victory"):
		return "思考链已解锁 · 击破 Gemini 托管壳"
	if field.world.boss.active:
		return "Grok · 护盾熄灭时射击"
	if s.chapters.colossus_offline():
		return "三节点已拆 · 靠近 Grok 试验门按 E"
	# The trial is optional. Follow the player past it as soon as they start clearing nodes.
	if s.trial_complete() or done.has("relay") or done.has("power") or done.has("cooling"):
		var remaining := PackedStringArray()
		if not done.has("relay"): remaining.append("中继")
		if not done.has("power"): remaining.append("供电")
		if not done.has("cooling"): remaining.append("散热")
		return "拆除剩余节点 · " + "、".join(remaining)
	if s.bot_hp > 0:
		return "向东跨过锚点，击败 Grok 哨兵 →" if s.at.x < field.World.ANCHOR.x else "击败 Grok 哨兵"
	if home and s.bag > 0:
		return "按 E 存入 %d 份噪声" % s.bag
	if home and not s.cleaning_unlocked:
		return "按 Q 交支线，解锁清洗"
	if s.mounted != "auto":
		return "前往标靶，试射%s" % s.Stats.CATALOG.attacks[s.mounted].name
	if s.learned.size() > 1:
		return "按 E 装配词条" if home and s.learned.has(field.home.selection) else "小窝按 F 选择已获得的词条，再按 E 装配"
	var need: int = s.RULES.module_cost - s.bank - s.bag
	if need > 0 and s.loot.total() > 0:
		return "清洗需 %d 份 · 前哨再拾取 %d 份噪声" % [s.RULES.module_cost, need]
	if not home:
		return "返回小窝，按 E 存入噪声" if s.bag else "返回小窝整备 ←"
	return "按 F 选择词条，按 E 清洗"

func goal() -> String:
	var s = field.run
	if field.active_slot == 3: return "按 Tab 编排，按数字键入队，再按 Tab 发射；鼠标控制方向"
	if field.active_slot == 4: return "小窝按 R 调整权重；首次完成前哨开启下一轮"
	if field.active_slot == 5: return story_goal(s)
	if s.bot_hp > 0: return "向东跨过锚点，击败 Grok 哨兵 →"
	if field.active_slot == 1 and s.bag >= s.Stats.bag_capacity(s.stats):
		if s.loot.total() > 0:
			return "拆除东侧中继，再进入过载区 →" if s.relay_hp else "走进红色过载区，核对复苏后收益 →"
		return "地面噪声已寄存，可再复苏、重载核对"
	if s.bag == 0 and s.bank == 0 and not s.module_owned: return "靠近菱形噪声包，数字表示份数"
	if s.module_tried: return "双弹已命中 · 向东可继续验证设施与首领重试"
	if s.equipped: return "向东前往标靶，试射并行弹丸 →"
	return "返回小窝，按 E 存入／清洗／装配 ←"

func refresh() -> void:
	var s = field.run
	zone.text = ("Grok 前哨" if s.at.x >= field.World.BOUNDARY else "小窝") + "   /   " + SLOT_NAMES[field.active_slot]
	vitals.text = "上下文  %d / %d      基础点  %.1f" % [s.hp, s.Stats.max_hp(s.stats), s.total_points()]
	stats.text = "随身噪声  %d / %d      地面  %d      小窝库存  %d      当前武器  %s" % [s.bag,s.Stats.bag_capacity(s.stats),s.loot.total(),s.bank,s.Stats.CATALOG.attacks[s.mounted].name]
	context.text = "参数 %.1f   吞吐 %.1f   带宽 %.1f    /    中继 %s   锚点 %s   CoT %s   RSI %s" % [s.stats["参数规模"],s.stats["算力吞吐"],s.stats["显存带宽"],"已拆" if s.relay_hp == 0 else "在线","边界" if s.anchor_lit else "小窝","已开" if s.cot_unlocked() else "锁定","已开" if s.rsi.enabled() else "锁定"]
	objective.text = goal()
	notice.text = field.storage_error if field.storage_error != "" else (field.hint if field.hint_time > 0 else "")
	if notice.text == "" and field.home.in_range(s):
		var title: String = s.Stats.CATALOG.attacks[field.home.selection].name
		if s.bag: notice.text = "E   存入噪声"
		elif not s.cleaning_unlocked:
			if field.active_slot != 5:
				notice.text = "此测试档清洗未解锁"
			elif s.bot_hp == 0:
				notice.text = "Q   交清洗支线"
			elif not s.cot_unlocked():
				notice.text = "清洗支线 · 击败 Grok 哨兵后回小窝"
		else: notice.text = "E   %s%s     F   选择词条" % ["装配／卸下 " if s.learned.has(field.home.selection) else "清洗 ", title]
	if notice.text == "" and s.at.distance_to(field.World.HAZARD) < 85:
		notice.text = "过载区 · 持续受到伤害"
	if field.cot.editing:
		panels.refresh_queue()
