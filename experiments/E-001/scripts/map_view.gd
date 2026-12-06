extends RefCounted
## All visuals are graybox geometry. Shapes carry the same cues as colors.
const FONT = preload("res://ui/m1-sc.otf")
const INK := Color("#102329")
const GRID := Color("#20373b")
const SEA := Color("#70d7c2")
const CYAN := Color("#9eece0")
const GOLD := Color("#f6c57a")
const HOT := Color("#fc8871")
const TEXT := Color("#d4e8e1")

static func poly(p: Vector2, radius: float, sides: int, angle: float = 0) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in sides:
		v.append(p + Vector2.from_angle(angle + i * TAU / sides) * radius)
	return v

static func plate(g: Node2D, p: Vector2, radius: float, sides: int, color: Color, angle: float = 0) -> void:
	var pts := poly(p, radius, sides, angle)
	g.draw_colored_polygon(pts, INK)
	pts.append(pts[0])
	g.draw_polyline(pts, color, 2, true)

static func label(g: Node2D, pos: Vector2, title: String, size: int = 15, color: Color = TEXT) -> void:
	g.draw_string(FONT, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func draw_map(g) -> void:
	g.draw_rect(Rect2(0, 0, g.WORLD_WIDTH, 608), Color("#101f25"))
	g.draw_rect(Rect2(650, 0, g.WORLD_WIDTH - 650, 608), Color("#19262b"))
	for x in range(0, int(g.WORLD_WIDTH), 40):
		g.draw_line(Vector2(x, 115), Vector2(x, 512), GRID, 1)
	for y in range(115, 514, 40):
		g.draw_line(Vector2(20, y), Vector2(g.WORLD_WIDTH - 20, y), GRID, 1)
	for x in range(40, int(g.WORLD_WIDTH) - 20, 40):
		var h := 9 if x % 200 == 0 else 4
		g.draw_line(Vector2(x, 503), Vector2(x, 503 + h), Color("#52706e"))
	for y in [128, 503]:
		g.draw_line(Vector2(20, y), Vector2(g.WORLD_WIDTH - 20, y), Color("#4d6968"), 1)
	g.draw_dashed_line(Vector2(g.BOUNDARY, 128), Vector2(g.BOUNDARY, 502), GOLD.darkened(0.3), 2, 7)
	label(g, Vector2(50, 164), "DEEPSEEK   /   小窝", 20, SEA)
	label(g, Vector2(675, 164), "GROK   /   前哨", 20, GOLD)
	g.draw_dashed_line(Vector2(290, 325), Vector2(718, 325), SEA.darkened(0.55), 2, 10)
	for x in [435, 565, 845]:
		g.draw_polyline(PackedVector2Array([Vector2(x - 8, 319), Vector2(x, 325), Vector2(x - 8, 331)]), SEA.darkened(0.3), 2)
	g.draw_circle(g.HOME, 80, Color("#173635"))
	g.draw_arc(g.HOME, 80, 0, TAU, 64, SEA.darkened(.22), 2, true)
	plate(g, g.HOME, 33, 6, SEA, PI / 6)
	g.draw_arc(g.HOME, 17, 0, TAU, 24, SEA, 2, true)
	label(g, g.HOME + Vector2(-41, 105), "小窝整备台", 16, CYAN)
	var lit: bool = g.run != null and g.run.anchor_lit
	plate(g, g.ANCHOR, 29, 4, SEA if lit else GOLD, -PI / 2)
	g.draw_circle(g.ANCHOR, 7, SEA if lit else GOLD)
	label(g, g.ANCHOR + Vector2(-37, 55), "边界锚点", 15)
	g.draw_circle(g.HAZARD, 62, Color("#3c3030"))
	g.draw_arc(g.HAZARD, 62, 0, TAU, 48, HOT, 2, true)
	for i in range(-2, 3):
		var p: Vector2 = g.HAZARD + Vector2(15 * i, 0)
		g.draw_line(p + Vector2(-11, 18), p + Vector2(11, -18), HOT.darkened(0.4), 3, true)
	label(g, g.HAZARD + Vector2(-42, 82), "过载区 / 危险", 14, HOT)
	var relay_hp: int = g.RULES.relay_health if g.run == null else g.run.relay_hp
	plate(g, g.RELAY, 28, 4, (Color.WHITE if g.flashes.has("relay") else GOLD) if relay_hp else GRID, PI / 4)
	if relay_hp:
		g.draw_line(g.RELAY - Vector2(0, 16), g.RELAY + Vector2(0, 16), GOLD, 5)
	label(g, g.RELAY + Vector2(-40, 53), "中继 / %d" % relay_hp if relay_hp else "中继已拆", 15, GOLD if relay_hp else TEXT)
	g.draw_arc(g.TARGET, 25, 0, TAU, 40, GOLD if g.flashes.has("target") else SEA, 2, true)
	g.draw_circle(g.TARGET, 8, GOLD if g.flashes.has("target") else GRID)
	label(g, g.TARGET + Vector2(-33, 54), "试射标靶", 15)
	var bot_hp: int = g.RULES.bot_health if g.run == null else g.run.bot_hp
	if bot_hp > 0:
		plate(g, g.BOT, 25, 6, Color.WHITE if g.flashes.has("bot") else HOT, PI / 6)
		g.draw_circle(g.BOT, 7, HOT)
		g.draw_rect(Rect2(g.BOT + Vector2(-25, -36), Vector2(50.0 * bot_hp / g.RULES.bot_health, 3)), HOT)
		label(g, g.BOT + Vector2(-35, 50), "Grok 哨兵", 15)
		if g.sentry.warning >= 0:
			var end: Vector2 = g.BOT + g.BOT.direction_to(g.sentry.locked_aim) * 355
			g.draw_dashed_line(g.BOT, end, HOT, 2, 8)
			g.draw_arc(g.BOT, 32, -PI/2, -PI/2 + TAU * (1.0 - g.sentry.warning / g.RULES.warning_time), 32, GOLD, 3, true)
	if g.run == null:
		return
	for id in g.run.loot.entries:
		var quantity: int = g.run.loot.amount(id)
		if quantity > 0:
			var p: Vector2 = g.run.loot.entries[id].at
			plate(g, p, 15, 4, GOLD)
			label(g, p + Vector2(-5, 5), str(quantity), 14, GOLD)
			label(g, p + Vector2(-16, 34), "噪声", 13, GOLD)
	for node in [["power", g.POWER, "供电"], ["cooling", g.COOLING, "散热"]]:
		var inactive: bool = g.run.chapters.cleared.has(node[0])
		plate(g, node[1], 24, 4, GRID if inactive else GOLD, PI / 4)
		label(g, node[1] + Vector2(-28, 48), node[2] + ("已拆" if inactive else "节点"))
	var won: bool = g.run.chapters.cleared.has("grok_victory")
	var shielded: bool = g.boss.active and g.boss.shield
	var gate_color := GRID if won else (CYAN if shielded else HOT)
	plate(g, g.BOSS_AT, 35, 6, Color.WHITE if g.flashes.has("boss") else gate_color, PI/6)
	if shielded:
		g.draw_arc(g.BOSS_AT, 46, 0, TAU, 40, CYAN, 4, true)
	var gate := "已通关" if won else "E 进入试验门"
	if g.boss.active:
		gate = "阶段 %d · %d/%d  %s" % [g.boss.phase, g.boss.hp, g.boss.MAX_HP, "护盾" if shielded else "破绽"]
	label(g, g.BOSS_AT + Vector2(-47,69), gate, 16, TEXT)
	plate(g, g.SHELL, 27, 5, SEA if won else GRID)
	label(g, g.SHELL + Vector2(-58,55), "Gemini 托管壳" if not g.run.chapters.cleared.has("gemini_released") else "Gemma 已接管")
	label(g, Vector2(1690,164), "COLOSSUS   /   外围设施", 20, GOLD)
	label(g, Vector2(2110,164), "GROK   /   机制试验门", 20, HOT)
	var at: Vector2 = g.run.at
	var d: Vector2 = g.aim
	var side := d.orthogonal()
	var fish := PackedVector2Array([at + d*20, at + d*4 + side*12, at - d*12 + side*9, at - d*21 + side*15, at - d*20 - side*14, at - d*12 - side*8, at + d*5 - side*11])
	g.draw_colored_polygon(fish, HOT if g.flashes.has("player") else CYAN)
	g.draw_circle(at + d*8 - side*4, 2.8, INK)
	g.draw_line(at + d*12, at + d*26, GOLD if g.run.equipped else SEA, 4, true)
