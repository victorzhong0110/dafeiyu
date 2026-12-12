extends PanelContainer
const Stats = preload("res://scripts/stats/vector.gd")
var hud
var game
var body: VBoxContainer
var summary: Label
var choices: Label
var source: OptionButton
var dest: OptionButton
var amount: SpinBox
var preview: Label
var outcome: Label
var future: OptionButton

func setup(parent_hud, font_theme: Theme) -> void:
	hud = parent_hud
	game = hud.field
	theme = font_theme
	position = Vector2(34, 118)
	add_theme_stylebox_override("panel", hud.style(Color("#122b31fa"), hud.TEAL))
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	add_child(body)
	hide()

func page(title: String) -> void:
	for item in body.get_children():
		body.remove_child(item)
		item.queue_free()
	hud.label(body, 23, hud.TEAL).text = title
	show()
	reset_size()

func open_chain() -> void:
	page("思考链编排")
	summary = hud.label(body, 16, hud.LIGHT)
	choices = hud.label(body, 15, hud.AMBER)
	var buttons := HBoxContainer.new()
	body.add_child(buttons)
	for i in game.cot.palette.size():
		var id: String = game.cot.palette[i]
		var title: String = game.Stats.CATALOG.attacks[id].name
		hud.button(buttons, "%d  %s" % [i + 1, title], game.cot.append.bind(id))
	var actions := HBoxContainer.new()
	body.add_child(actions)
	hud.button(actions, "撤回末项", game.cot.undo)
	hud.button(actions, "恢复时间并发射  Tab", game.toggle_chain)
	refresh_queue()

func refresh_queue() -> void:
	summary.text = "时间 15%%    队列 %d / %d" % [game.cot.queue.size(), game.cot.capacity]
	var names := PackedStringArray()
	for id in game.cot.queue:
		names.append(game.Stats.CATALOG.attacks[id].name)
	choices.text = "按数字键或点击词条" if names.is_empty() else " → ".join(names)

func selector(parent: Control, allow_teacher := false) -> OptionButton:
	var box := OptionButton.new()
	if allow_teacher:
		box.add_item("全按老师")
	for key in game.Stats.CATALOG.attributes:
		box.add_item(key)
	parent.add_child(box)
	return box

func open_rsi() -> void:
	page("RSI · 小窝权重整备")
	summary = hud.label(body, 16, hud.LIGHT)
	var row := HBoxContainer.new()
	body.add_child(row)
	source = selector(row)
	hud.label(row, 16, hud.MUTED).text = "移至"
	dest = selector(row)
	dest.select(5)
	amount = SpinBox.new()
	amount.min_value = 0
	amount.max_value = maxf(1, game.run.total_points())
	amount.step = 0.1
	amount.value = 1.0
	row.add_child(amount)
	hud.button(row, "提交搬点", commit_transfer)
	preview = hud.label(body, 16, hud.AMBER)
	preview.custom_minimum_size.x = 640
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var line := HBoxContainer.new()
	body.add_child(line)
	hud.label(line, 16, hud.MUTED).text = "未来成长偏好"
	future = selector(line, true)
	var pref: Dictionary = game.run.rsi.preference
	for i in game.Stats.CATALOG.attributes.size():
		if pref.get(game.Stats.CATALOG.attributes[i], 0) > 0:
			future.select(i + 1)
			break
	hud.button(line, "保存偏好", save_preference)
	outcome = hud.label(body, 15, hud.LIGHT)
	hud.button(body, "返回前哨  R", game.toggle_rsi)
	for box in [source, dest]:
		box.item_selected.connect(func(_i): refresh_rsi())
	amount.value_changed.connect(func(_v): refresh_rsi())
	refresh_rsi()

func proposal() -> Dictionary:
	var proposed: Dictionary = game.run.stats.duplicate()
	proposed[source.get_item_text(source.selected)] -= amount.value
	proposed[dest.get_item_text(dest.selected)] += amount.value
	return proposed

func refresh_rsi() -> void:
	var s = game.run
	var values := PackedStringArray()
	for key in game.Stats.CATALOG.attributes:
		values.append("%s %.1f" % [key,s.stats[key]])
	summary.text = "轮 %d    总权重 %.1f    可搬 %.1f    未来可选 %.0f%%\n%s" % [s.rsi.rounds.size(),s.total_points(),s.rsi.available(),100*s.rsi.fraction(),"   ".join(values)]
	var next := proposal()
	var cost: float = s.rsi.cost(s.stats, next)
	if cost < 0:
		preview.text = "预览超出属性或余额"
		return
	var lines := PackedStringArray()
	lines.append("使用 %.1f，剩余 %.1f · 移回需再使用额度" % [cost, maxf(0.0,s.rsi.available()-cost)])
	var changes := effect_changes(s.stats, next)
	if not changes.is_empty():
		lines.append("   ".join(changes))
	var excess: int = s.overflow_for(next)
	if excess > 0:
		lines.append("超出容量的 %d 份噪声将存入小窝" % excess)
	preview.text = "\n".join(lines)

func effect_changes(before: Dictionary, after: Dictionary) -> PackedStringArray:
	var changes := PackedStringArray()
	for pair in [
		["弹丸伤害 %d→%d", Stats.power(before), Stats.power(after)],
		["射击间隔 %.1f→%.1f ms", 1000*Stats.interval(before), 1000*Stats.interval(after)],
		["移动 %.1f→%.1f px/s", Stats.movement(before), Stats.movement(after)],
		["散射 %.2f→%.2f mrad", 1000*Stats.dispersion(before), 1000*Stats.dispersion(after)],
		["上下文 %d→%d", Stats.max_hp(before), Stats.max_hp(after)],
		["随身容量 %d→%d", Stats.bag_capacity(before), Stats.bag_capacity(after)],
		["队列 %d→%d", Stats.queue_size(before), Stats.queue_size(after)],
	]:
		if pair[1] != pair[2]:
			changes.append(pair[0] % [pair[1],pair[2]])
	if before["自我改进能力"] != after["自我改进能力"]:
		changes.append("自改下一轮生效")
	return changes

func commit_transfer() -> void:
	var old_bag: int = game.run.bag
	if game.home.redistribute(game.run, proposal()):
		var stored: int = old_bag - game.run.bag
		outcome.text = "权重已提交"
		if stored > 0:
			outcome.text += " · 已存入小窝 %d 份" % stored
		if not game.persist():
			outcome.text = game.storage_error
	else:
		outcome.text = "提交未生效 · 核对可用权重与本轮余额"
	refresh_rsi()

func save_preference() -> void:
	var weights := {}
	if future.selected > 0:
		weights = game.Stats.blank()
		weights[future.get_item_text(future.selected)] = 1.0
	if game.home.prefer(game.run, weights):
		outcome.text = "偏好已保存，从下一笔蒸馏起生效" if game.persist() else game.storage_error
