class_name SmokeCheck
extends RefCounted

var _errors: PackedStringArray = []

func run(room: Node2D) -> int:
	_errors = PackedStringArray()
	_check_data()
	_check_quant()
	_check_heat(room)
	_check_battlefield(room.get_tree())
	_check_clean_and_cot()
	_check_hooks()
	Engine.time_scale = 1.0
	GameState.mode = GameMode.Id.MAIN_STORY
	ContextCompression.clear_handler()
	if _errors.is_empty():
		return 0
	for line in _errors:
		print("SMOKE_FAIL %s" % line)
		push_error(line)
	return 1

func _fail(message: String) -> void:
	_errors.append(message)

func _check_data() -> void:
	if GameState.loadout == null or GameState.loadout.weapon == null:
		_fail("局外改装没有读到武器")
		return
	if GameState.loadout.weapon.weapon_name != "蒸馏枪":
		_fail("武器名应来自改装数据")
	if GameState.loadout.weapon.attacks.size() != 3:
		_fail("同一把武器上应有三种攻击")
	var seen := {}
	for attack in GameState.loadout.weapon.attacks:
		seen[int(attack.id)] = true
	if seen.size() != 3:
		_fail("三种攻击的类型重复了")
	if GameState.weight_catalog.size() < 8:
		_fail("权重目录不完整")
	if GameState.status_effect(StatusEffectDef.Kind.OVERHEAT) == null:
		_fail("过热降频状态没有装载")
	if GameState.status_effect(StatusEffectDef.Kind.HALLUCINATION) == null:
		_fail("预留敌人状态没有装载")
	if GameState.chapter == null or GameState.chapter.next_implemented:
		_fail("下一章钩子应保持未实装")

func _check_quant() -> void:
	var low: Dictionary = AffixSystem.quant_profile(0.15)
	var high: Dictionary = AffixSystem.quant_profile(1.0)
	if float(high["damage_mul"]) <= float(low["damage_mul"]):
		_fail("量化精度提高后威力没有上升")
	if float(high["spread_mul"]) >= float(low["spread_mul"]):
		_fail("量化精度提高后散射没有收束")
	if float(high["energy_mul"]) <= float(low["energy_mul"]):
		_fail("量化精度提高后能耗没有增加")

func _check_heat(room: Node) -> void:
	var host := StatusHost.new()
	var sink := HeatSink.new()
	room.add_child(host)
	room.add_child(sink)
	sink.bind(host)
	sink.notify_combat(5.0, true)
	if host.has(StatusEffectDef.Kind.OVERHEAT):
		_fail("散热节点在场时不应过热")
	var key := EngineeringNodeDef.role_key(EngineeringNodeDef.Role.COOLING)
	GameState.nodes_up[key] = false
	sink.heat = 0.0
	sink.notify_combat(5.0, true)
	if not host.has(StatusEffectDef.Kind.OVERHEAT):
		_fail("散热节点瓦解后，持续攻击应进入过热降频")
	GameState.nodes_up[key] = true
	host.free()
	sink.free()

func _check_battlefield(tree: SceneTree) -> void:
	var player := tree.get_first_node_in_group("player")
	if player == null:
		_fail("玩家没有生成")
	var colossus := tree.get_first_node_in_group("colossus") as Colossus
	if colossus == null:
		_fail("Colossus 没有生成")
		return
	var before := colossus.hp
	colossus.receive_hit(_fat())
	if not is_equal_approx(colossus.hp, before):
		_fail("三节点未拆时 Colossus 不应掉血")
	var power := _node(tree, EngineeringNodeDef.Role.POWER)
	var interval_before := GameState.spawn_interval()
	if not _kill(power):
		_fail("供电节点没有被打掉")
	elif GameState.spawn_interval() <= interval_before:
		_fail("供电节点瓦解后产怪间隔应变长")
	if is_equal_approx(GameState.attack_interval_scale(), 1.0):
		_fail("供电节点瓦解后敌方攻击间隔应变长")
	if not _kill(_node(tree, EngineeringNodeDef.Role.COOLING)):
		_fail("散热节点没有被打掉")
	if not _kill(_node(tree, EngineeringNodeDef.Role.SWITCH)):
		_fail("交换机塔没有被打掉")
	if GameState.colossus_shielded():
		_fail("三节点瓦解后护盾应解除")
	var guard := 0
	while not GameState.colossus_paralyzed and guard < 6:
		colossus.receive_hit(_fat())
		guard += 1
	if not GameState.colossus_paralyzed:
		_fail("Colossus 没有瘫痪")
	var boss := tree.get_first_node_in_group("boss") as GrokBoss
	if boss == null or not boss.active or not GameState.boss_active:
		_fail("瘫痪 Colossus 后应接入 Grok")

func _check_clean_and_cot() -> void:
	GameState.add_noise(18)
	var guard := 0
	while GameState.weights.is_empty() and guard < 12:
		GameState.clean_cooldown = 0.0
		GameState.active_clean()
		guard += 1
	if GameState.weights.is_empty():
		_fail("噪声没有洗出权重")
		return
	if not GameState.try_mount_next():
		_fail("权重没有挂上武器")
	elif GameState.mounted_weights().size() != 1:
		_fail("武器挂载数量不对")
	GameState.unmount_last()
	if not GameState.mounted_weights().is_empty():
		_fail("卸下后武器槽应为空")
	GameState.cot_unlocked = true
	CotOrchestrator.begin_pause()
	if not is_equal_approx(Engine.time_scale, CotOrchestrator.SLOW_SCALE):
		_fail("思考链半暂停没有压低世界时间")
	if not CotOrchestrator.enqueue(GameState.weights[0]):
		_fail("权重没有排进思考链")
	CotOrchestrator.release()
	if not is_equal_approx(Engine.time_scale, 1.0):
		_fail("解除半暂停后时间倍率应恢复")
	if not CotOrchestrator.running:
		_fail("思考链没有开始释放")
	var spins := 0
	while CotOrchestrator.running and spins < 40:
		CotOrchestrator._process(0.5)
		spins += 1
	if CotOrchestrator.running:
		_fail("思考链没有释放完")
	if not is_equal_approx(Engine.time_scale, 1.0):
		_fail("思考链结束后时间倍率异常")

func _check_hooks() -> void:
	var slot := HarnessSlot.new()
	var component := HarnessComponent.new()
	component.id = "smoke"
	GameState.mode = GameMode.Id.MAIN_STORY
	if slot.attach(component):
		_fail("主线不应装上 Harness")
	GameState.mode = GameMode.Id.ENDLESS
	if not slot.attach(component):
		_fail("无尽模式应接受 Harness")
	var bus := DshBus.new()
	var plugin := DshPlugin.new()
	plugin.id = "smoke"
	GameState.mode = GameMode.Id.MAIN_STORY
	if bus.install(plugin):
		_fail("主线不应安装 dsh")
	GameState.mode = GameMode.Id.ENDLESS
	if not bus.install(plugin):
		_fail("无尽模式应接受 dsh")
	ContextCompression.set_handler(func(_hp: float, _max_hp: float, _incoming: float) -> Dictionary:
		return {"applied": true, "heal": 20.0}
	)
	GameState.mode = GameMode.Id.MAIN_STORY
	GameState.hp = 50.0
	GameState.hurt(10.0)
	if not is_equal_approx(GameState.hp, 40.0):
		_fail("主线应忽略上下文压缩")
	GameState.mode = GameMode.Id.ENDLESS
	GameState.hp = 40.0
	GameState.hurt(15.0)
	if not is_equal_approx(GameState.hp, 60.0):
		_fail("无尽模式注册钩子后，濒死结算应走上下文压缩")
	slot.free()
	bus.free()

func _node(tree: SceneTree, role: EngineeringNodeDef.Role) -> EngineeringNode:
	for node in tree.get_nodes_in_group("engineering_node"):
		var site := node as EngineeringNode
		if site != null and site.definition != null and site.definition.role == role:
			return site
	return null

func _kill(site: EngineeringNode) -> bool:
	if site == null:
		return false
	var guard := 0
	while not site.destroyed and guard < 6:
		site.receive_hit(_fat())
		guard += 1
	return site.destroyed

func _fat() -> DamagePacket:
	var packet := DamagePacket.new()
	packet.amount = 100000.0
	packet.armor_pierce = 1.0
	packet.structure_bonus = 2.0
	packet.from_player = true
	packet.attack_id = int(AttackProfile.Id.ATTENTION)
	return packet
