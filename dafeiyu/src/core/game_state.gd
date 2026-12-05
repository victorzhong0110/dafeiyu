extends Node

const CORE_WEIGHT_ID := "grok_cot_core"

var mode: GameMode.Id = GameMode.Id.MAIN_STORY
var chapter: ChapterHook
var loadout: Loadout
var battlefield: BattlefieldConfig
var base_stats: StatBlock
var hp := 100.0
var max_hp := 100.0
var noise := 0.0
var clean_buffer := 0.0
var clean_cooldown := 0.0
var weights: Array[WeightInstance] = []
var weight_catalog: Array[WeightDef] = []
var status_catalog: Dictionary = {}
var nodes_up: Dictionary = {}
var cot_unlocked := false
var colossus_paralyzed := false
var boss_active := false
var boss_defeated := false
var chapter_cleared := false
var core_granted := false
var ready_run := false
var player_status: StatusHost
var cot := CotRuntime.new()
var dsh: DshBus
var _next_uid := 1

class CotRuntime extends RefCounted:
	var active := false
	var damage_mul := 1.0
	var fire_rate_mul := 1.0
	var spread_mul := 1.0
	var speed_mul := 1.0
	var armor_pierce := 0.0
	var grok_bonus := 0.0
	var clean_mul := 1.0
	var force_attack := -1
	var inflict_overheat := false
	var streak_mul := 1.0

	func clear() -> void:
		active = false
		damage_mul = 1.0
		fire_rate_mul = 1.0
		spread_mul = 1.0
		speed_mul = 1.0
		armor_pierce = 0.0
		grok_bonus = 0.0
		clean_mul = 1.0
		force_attack = -1
		inflict_overheat = false
		streak_mul = 1.0

	func begin_base() -> void:
		active = true
		damage_mul = 1.15
		fire_rate_mul = 1.0
		spread_mul = 1.0
		speed_mul = 1.0
		armor_pierce = 0.35
		grok_bonus = 0.25
		clean_mul = 1.8
		force_attack = -1
		inflict_overheat = false
		streak_mul = 1.0

func _ready() -> void:
	dsh = DshBus.new()
	dsh.name = "DshBus"
	add_child(dsh)

func start_run() -> bool:
	ready_run = false
	player_status = null
	mode = GameMode.Id.MAIN_STORY
	cot_unlocked = false
	colossus_paralyzed = false
	boss_active = false
	boss_defeated = false
	chapter_cleared = false
	core_granted = false
	noise = 0.0
	clean_buffer = 0.0
	clean_cooldown = 0.0
	weights.clear()
	_next_uid = 1
	cot.clear()
	ContextCompression.clear_handler()
	if dsh != null:
		dsh.clear()
	_reset_nodes()
	if not _load_content():
		push_error("第一章数据不完整，灰盒没有启动")
		return false
	base_stats = loadout.base_stats.clone()
	max_hp = base_stats.context_capacity
	hp = max_hp
	Engine.time_scale = 1.0
	CotOrchestrator.reset()
	ready_run = true
	refresh_max_hp()
	GameEvents.run_reset.emit()
	GameEvents.hp_changed.emit(hp, max_hp)
	GameEvents.noise_changed.emit(noise, clean_ratio())
	GameEvents.banner.emit("%s · 数据清洗已接入" % chapter.display_name)
	return true

func _process(delta: float) -> void:
	if not ready_run or battlefield == null:
		return
	if clean_cooldown > 0.0:
		clean_cooldown = maxf(clean_cooldown - delta, 0.0)
	_tick_clean(delta)

func _load_content() -> bool:
	chapter = load(ContentCatalog.CHAPTER) as ChapterHook
	loadout = load(ContentCatalog.LOADOUT) as Loadout
	battlefield = load(ContentCatalog.BATTLEFIELD) as BattlefieldConfig
	weight_catalog.clear()
	for path in ContentCatalog.WEIGHTS:
		var loaded := load(path) as WeightDef
		if loaded == null:
			push_error("权重读取失败 %s" % path)
			continue
		weight_catalog.append(loaded)
	status_catalog.clear()
	for path in ContentCatalog.STATUSES:
		var effect := load(path) as StatusEffectDef
		if effect == null:
			push_error("状态读取失败 %s" % path)
			continue
		status_catalog[int(effect.kind)] = effect
	if chapter == null or loadout == null or loadout.weapon == null or loadout.base_stats == null:
		return false
	if battlefield == null or weight_catalog.is_empty():
		return false
	if loadout.weapon.attacks.is_empty():
		var built: Array[AttackProfile] = []
		for path in [
			"res://data/attacks/autoregressive.tres",
			"res://data/attacks/multi_head.tres",
			"res://data/attacks/attention.tres",
		]:
			var attack := load(path) as AttackProfile
			if attack != null:
				built.append(attack)
		loadout.weapon.attacks = built
	return not loadout.weapon.attacks.is_empty()

func _reset_nodes() -> void:
	nodes_up = {
		EngineeringNodeDef.role_key(EngineeringNodeDef.Role.POWER): true,
		EngineeringNodeDef.role_key(EngineeringNodeDef.Role.COOLING): true,
		EngineeringNodeDef.role_key(EngineeringNodeDef.Role.SWITCH): true,
	}

func status_effect(kind: StatusEffectDef.Kind) -> StatusEffectDef:
	return status_catalog.get(int(kind)) as StatusEffectDef

func is_node_up(role: EngineeringNodeDef.Role) -> bool:
	return bool(nodes_up.get(EngineeringNodeDef.role_key(role), true))

func set_node_down(role: EngineeringNodeDef.Role) -> void:
	var key := EngineeringNodeDef.role_key(role)
	if not bool(nodes_up.get(key, false)):
		return
	nodes_up[key] = false
	GameEvents.node_destroyed.emit(role)
	if all_nodes_down():
		GameEvents.all_nodes_down.emit()

func all_nodes_down() -> bool:
	if nodes_up.is_empty():
		return false
	for key in nodes_up.keys():
		if bool(nodes_up[key]):
			return false
	return true

func colossus_shielded() -> bool:
	return not colossus_paralyzed and not all_nodes_down()

func spawn_interval() -> float:
	if battlefield == null:
		return 99.0
	var scale := battlefield.power_up_spawn_scale
	if not is_node_up(EngineeringNodeDef.Role.POWER):
		scale = battlefield.power_down_spawn_scale
	return battlefield.spawn_interval * scale

func attack_interval_scale() -> float:
	if battlefield == null or is_node_up(EngineeringNodeDef.Role.POWER):
		return 1.0
	return battlefield.power_down_attack_scale

func notify_colossus_paralyzed() -> void:
	if colossus_paralyzed:
		return
	colossus_paralyzed = true
	GameEvents.colossus_paralyzed.emit()
	GameEvents.banner.emit("Colossus 瘫痪 · 停止产怪")

func notify_boss_activated() -> void:
	if boss_active:
		return
	boss_active = true
	GameEvents.boss_activated.emit()

func notify_boss_defeated() -> void:
	if boss_defeated:
		return
	boss_defeated = true
	chapter_cleared = true
	boss_active = false
	if not cot_unlocked:
		cot_unlocked = true
		GameEvents.cot_unlock_changed.emit(true)
	if not core_granted:
		core_granted = true
		var core := find_weight_def(CORE_WEIGHT_ID)
		if core != null:
			mint_weight(core, false)
	var next_id := "gemini"
	var next_ready := false
	if chapter != null:
		next_id = chapter.next_chapter_id
		next_ready = chapter.next_implemented
	GameEvents.boss_defeated.emit()
	GameEvents.chapter_cleared.emit(next_id)
	var tail := "残留集群可验证思考链"
	if next_ready:
		GameEvents.banner.emit("第一章通关 · 获得完整思考链 · %s" % tail)
	else:
		GameEvents.banner.emit("第一章通关 · 获得完整思考链 · %s · 下一章 %s 未实装" % [tail, next_id])

func mounted_weights() -> Array[WeightInstance]:
	var result: Array[WeightInstance] = []
	for inst in weights:
		if inst.mounted:
			result.append(inst)
	return result

func weapon_slot_count() -> int:
	return clampi(1 + int(AffixSystem.persistent().memory_bandwidth), 1, 4)

func cot_slot_count() -> int:
	return clampi(2 + int(AffixSystem.persistent().memory_bandwidth * 2.0), 2, 6)

func find_weight_def(id: String) -> WeightDef:
	for definition in weight_catalog:
		if definition.id == id:
			return definition
	return null

func find_weight_instance(uid: int) -> WeightInstance:
	for inst in weights:
		if inst.uid == uid:
			return inst
	return null

func add_noise(amount: int) -> void:
	if amount <= 0:
		return
	noise += float(amount)
	GameEvents.noise_changed.emit(noise, clean_ratio())

func clean_ratio() -> float:
	if battlefield == null or battlefield.noise_per_weight <= 0.0:
		return 0.0
	return clampf(clean_buffer / battlefield.noise_per_weight, 0.0, 1.0)

func clean_speed() -> float:
	if not ready_run or battlefield == null:
		return 0.0
	return battlefield.clean_rate * AffixSystem.resolved().throughput * cot.clean_mul

func active_clean() -> void:
	if not ready_run or battlefield == null:
		return
	if noise <= 0.0:
		GameEvents.banner.emit("没有可清洗的噪声")
		return
	if clean_cooldown > 0.0:
		return
	var chunk := battlefield.active_clean_chunk * AffixSystem.resolved().throughput
	_pour(minf(noise, chunk))
	clean_cooldown = battlefield.active_clean_cooldown

func try_mount_next() -> bool:
	if CotOrchestrator.open or CotOrchestrator.running:
		GameEvents.banner.emit("思考链释放中")
		return false
	if mounted_weights().size() >= weapon_slot_count():
		GameEvents.banner.emit("武器挂载槽已满")
		return false
	for inst in weights:
		if inst.mounted or inst.definition == null:
			continue
		inst.mounted = true
		refresh_max_hp()
		GameEvents.weight_mount_changed.emit()
		GameEvents.stats_changed.emit()
		GameEvents.banner.emit("挂载 · %s" % inst.definition.display_name)
		return true
	GameEvents.banner.emit("没有可挂载的权重")
	return false

func unmount_last() -> void:
	if CotOrchestrator.open or CotOrchestrator.running:
		GameEvents.banner.emit("思考链释放中")
		return
	var mounted := mounted_weights()
	if mounted.is_empty():
		return
	var inst := mounted[mounted.size() - 1]
	inst.mounted = false
	refresh_max_hp()
	GameEvents.weight_mount_changed.emit()
	GameEvents.stats_changed.emit()
	var label := "权重"
	if inst.definition != null:
		label = inst.definition.display_name
	GameEvents.banner.emit("卸下 · %s" % label)

func refresh_max_hp() -> void:
	var next := AffixSystem.persistent().context_capacity
	var gained := next - max_hp
	max_hp = next
	if gained > 0.0 and hp > 0.0:
		hp += gained
	hp = minf(hp, max_hp)
	GameEvents.hp_changed.emit(hp, max_hp)

func hurt(amount: float) -> void:
	if amount <= 0.0 or hp <= 0.0 or not ready_run:
		return
	var compressed := ContextCompression.try_apply(hp, max_hp, amount)
	if bool(compressed.get("applied", false)):
		hp = minf(max_hp, hp + float(compressed.get("heal", 0.0)))
		GameEvents.hp_changed.emit(hp, max_hp)
		GameEvents.banner.emit("上下文压缩")
		return
	hp = maxf(0.0, hp - amount)
	GameEvents.hp_changed.emit(hp, max_hp)
	if hp <= 0.0:
		GameEvents.player_died.emit()

func heal(amount: float) -> void:
	if hp <= 0.0 or amount <= 0.0:
		return
	hp = minf(max_hp, hp + amount)
	GameEvents.hp_changed.emit(hp, max_hp)

func begin_cot(total_duration: float) -> void:
	cot.begin_base()
	var effect := status_effect(StatusEffectDef.Kind.COT_ACTIVE)
	if effect != null and player_status != null and is_instance_valid(player_status):
		var live := effect.duplicate() as StatusEffectDef
		if live != null:
			live.duration = total_duration + 0.05
			player_status.apply(live)

func restore_cot_base() -> void:
	if cot.active:
		cot.begin_base()
	else:
		cot.clear()

func apply_cot_step(definition: WeightDef) -> void:
	restore_cot_base()
	match definition.cot_action:
		WeightDef.CotAction.NONE:
			pass
		WeightDef.CotAction.HEAL:
			heal(definition.cot_magnitude)
		WeightDef.CotAction.FIRE_RATE:
			cot.fire_rate_mul = definition.cot_magnitude
		WeightDef.CotAction.PRECISION_BURST:
			cot.spread_mul = 0.45
			cot.damage_mul *= definition.cot_magnitude
		WeightDef.CotAction.SPEED_BURST:
			cot.speed_mul = definition.cot_magnitude
		WeightDef.CotAction.FORCE_ATTACK:
			cot.force_attack = int(definition.cot_attack)
			if definition.cot_attack == AttackProfile.Id.AUTOREGRESSIVE:
				cot.streak_mul = definition.cot_magnitude
			elif definition.cot_attack == AttackProfile.Id.MULTI_HEAD:
				cot.fire_rate_mul = maxf(cot.fire_rate_mul, 1.25)
			elif definition.cot_attack == AttackProfile.Id.ATTENTION:
				cot.armor_pierce += 0.12
			else:
				push_error("思考链指向了未知攻击")
		WeightDef.CotAction.INFLICT_OVERHEAT:
			cot.inflict_overheat = true
		WeightDef.CotAction.GROK_DISTILL:
			cot.damage_mul *= definition.cot_magnitude
			cot.armor_pierce = maxf(cot.armor_pierce, 0.9)
			cot.grok_bonus = maxf(cot.grok_bonus, definition.grok_damage_bonus)
			cot.clean_mul = maxf(cot.clean_mul, definition.clean_speed_bonus)
		_:
			push_error("未处理的思考链动作")

func end_cot() -> void:
	cot.clear()
	if player_status != null and is_instance_valid(player_status):
		player_status.clear_kind(StatusEffectDef.Kind.COT_ACTIVE)

func toggle_mode() -> void:
	if mode == GameMode.Id.MAIN_STORY:
		mode = GameMode.Id.ENDLESS
	else:
		mode = GameMode.Id.MAIN_STORY
	GameEvents.mode_changed.emit(mode)
	GameEvents.banner.emit(GameMode.label(mode))

func toggle_cot_debug() -> void:
	cot_unlocked = not cot_unlocked
	GameEvents.cot_unlock_changed.emit(cot_unlocked)
	GameEvents.banner.emit("思考链调试 · %s" % ("开启" if cot_unlocked else "关闭"))

func grant_debug_noise() -> void:
	if battlefield == null:
		return
	add_noise(int(battlefield.noise_per_weight))
	GameEvents.banner.emit("调试 · 注入噪声")

func _tick_clean(delta: float) -> void:
	if noise <= 0.0:
		return
	_pour(minf(noise, clean_speed() * delta))

func _pour(amount: float) -> void:
	if amount <= 0.0 or battlefield == null:
		return
	noise -= amount
	clean_buffer += amount
	var need := battlefield.noise_per_weight
	while clean_buffer >= need:
		clean_buffer -= need
		_mint_random()
	GameEvents.noise_changed.emit(noise, clean_ratio())

func _mint_random() -> void:
	var pool: Array[WeightDef] = []
	for definition in weight_catalog:
		if definition.in_clean_pool:
			pool.append(definition)
	if pool.is_empty():
		push_error("清洗池是空的")
		return
	mint_weight(pool[randi() % pool.size()])

func mint_weight(definition: WeightDef, announce: bool = true) -> WeightInstance:
	var inst := WeightInstance.new(_next_uid, definition)
	_next_uid += 1
	weights.append(inst)
	GameEvents.weight_minted.emit(inst)
	if announce and definition != null:
		GameEvents.banner.emit("提纯权重 · %s" % definition.display_name)
	return inst
