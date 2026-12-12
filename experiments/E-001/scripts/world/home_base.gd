extends RefCounted
const State = preload("res://scripts/run_state.gd")
var selection := "parallel"

func in_range(state: State) -> bool:
	return state.at.distance_to(State.HOME) < 88

func operate(s: State) -> String:
	if not in_range(s):
		return ""
	if s.bag > 0:
		return "已存入小窝：%d 份噪声" % s.deposit()
	var title: String = s.Stats.CATALOG.attacks[selection].name
	if s.learned.has(selection):
		s.mounted = "auto" if s.mounted == selection else selection
		return "当前装配：" + str(s.Stats.CATALOG.attacks[s.mounted].name)
	if not s.cleaning_unlocked:
		return "未解锁清洗 · 噪声已安全存放"
	if s.craft(selection):
		return "清洗完成 · 获得%s，按 E 装配" % title
	return "清洗%s需要 %d 份库存" % [title, s.RULES.module_cost]

func cycle(s: State) -> void:
	if in_range(s):
		var ids := ["parallel", "focus", "rag", "deflect"]
		selection = ids[(ids.find(selection) + 1) % ids.size()]

func turn_in(s: State) -> bool:
	if not in_range(s) or s.bot_hp > 0 or s.cleaning_unlocked:
		return false
	s.cleaning_unlocked = true
	return true

func redistribute(s: State, proposed: Dictionary) -> bool:
	if not in_range(s) or not s.rsi.commit(s.stats, proposed):
		return false
	s.hp = mini(s.hp, s.Stats.max_hp(s.stats))
	s.store_overflow()
	return true

func prefer(s: State, weights: Dictionary) -> bool:
	return in_range(s) and s.rsi.set_preference(weights)
