class_name DistillWeapon
extends Node2D

var config: WeaponConfig
var attack_id: AttackProfile.Id = AttackProfile.Id.AUTOREGRESSIVE
var _cooldown := 0.0
var _streak_target := 0
var _streak := 0
var _streak_timer := 0.0
var _muzzle: Marker2D

func _ready() -> void:
	_muzzle = Marker2D.new()
	_muzzle.position = Vector2(30, 0)
	add_child(_muzzle)

func bind(next_config: WeaponConfig, default_attack: AttackProfile.Id) -> void:
	config = next_config
	attack_id = default_attack
	if config != null and config.find_attack(int(attack_id)) == null and not config.attacks.is_empty():
		attack_id = config.attacks[0].id

func cycle(step: int = 1) -> void:
	if config == null or config.attacks.is_empty():
		return
	var index := config.index_of(attack_id)
	var next := config.attacks[posmod(index + step, config.attacks.size())]
	attack_id = next.id
	GameEvents.banner.emit(next.display_name)

func select_index(index: int) -> void:
	if config == null or index < 0 or index >= config.attacks.size():
		return
	attack_id = config.attacks[index].id
	GameEvents.banner.emit(config.attacks[index].display_name)

func current_profile() -> AttackProfile:
	if config == null:
		return null
	if GameState.cot.force_attack >= 0:
		var forced := config.find_attack(GameState.cot.force_attack)
		if forced != null:
			return forced
	return config.find_attack(int(attack_id))

func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_streak_timer -= delta
	if _streak_timer <= 0.0:
		_streak = 0
		_streak_target = 0
	if CotOrchestrator.open or GameState.hp <= 0.0:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		try_fire()

func try_fire() -> void:
	if _cooldown > 0.0 or config == null or GameState.hp <= 0.0 or CotOrchestrator.open:
		return
	var profile := current_profile()
	if profile == null:
		return
	_cooldown = _interval(profile)
	var amount := _shot_damage(profile)
	var origin := _muzzle.global_position
	var aim := get_global_mouse_position() - origin
	if aim.length_squared() < 4.0:
		aim = Vector2.from_angle(rotation)
	aim = aim.normalized()
	if profile.beam_range > 0.0:
		_beam(origin, aim, amount, profile)
		return
	_pellets(origin, aim, amount, profile)

func resolve_hit(body: Node, packet: DamagePacket) -> DamagePacket:
	var dealt := packet.cloned()
	if dealt.attack_id != int(AttackProfile.Id.AUTOREGRESSIVE):
		return dealt
	var mul := _streak_multiplier(body.get_instance_id(), dealt.streak_step, dealt.streak_cap)
	dealt.amount *= mul
	dealt.streak_mul = mul
	return dealt

func _pellets(origin: Vector2, aim: Vector2, amount: float, profile: AttackProfile) -> void:
	var stats := AffixSystem.resolved()
	var quant: Dictionary = AffixSystem.quant_profile(stats.quant_precision)
	var spread := profile.spread_degrees * float(quant["spread_mul"]) * GameState.cot.spread_mul
	var count := profile.pellets
	if profile.id == AttackProfile.Id.MULTI_HEAD and GameState.cot.force_attack == int(AttackProfile.Id.MULTI_HEAD):
		count += 2
	count = maxi(count, 1)
	for i in count:
		var offset := 0.0
		if count > 1:
			offset = (float(i) / float(count - 1) - 0.5) * spread
		var dir := aim.rotated(deg_to_rad(offset))
		Shot.spawn(
			origin,
			dir,
			profile.projectile_speed,
			profile.lifetime,
			profile.projectile_length,
			profile.color,
			_packet(amount, profile),
			profile.pierce,
			true,
			resolve_hit
		)

func _beam(origin: Vector2, aim: Vector2, amount: float, profile: AttackProfile) -> void:
	var space := get_world_2d().direct_space_state
	var end := origin + aim * profile.beam_range
	var cursor := origin
	var last := end
	var exclude: Array[RID] = []
	var left := profile.pierce + 1
	while left > 0:
		var query := PhysicsRayQueryParameters2D.create(cursor, end)
		query.collision_mask = Layers.ENEMY | Layers.STRUCTURE | Layers.WORLD
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			last = end
			break
		last = hit.position
		var body: Object = hit.collider
		exclude.append(hit.rid)
		if body is Node and (body as Node).is_in_group("world_wall"):
			break
		if body is Node and (body as Node).has_method("receive_hit"):
			var node := body as Node
			node.receive_hit(_packet(amount, profile))
			if node.has_method("absorb_shot") and bool(node.absorb_shot()):
				break
		left -= 1
		cursor = hit.position + aim * 8.0
		if cursor.distance_to(end) < 6.0:
			break
	BeamTracer.spawn(origin, last, profile.color)

func _packet(amount: float, profile: AttackProfile) -> DamagePacket:
	var packet := DamagePacket.new()
	packet.amount = amount
	packet.attack_id = int(profile.id)
	packet.armor_pierce = profile.armor_pierce + GameState.cot.armor_pierce
	packet.structure_bonus = profile.structure_bonus
	packet.grok_bonus = GameState.cot.grok_bonus
	packet.streak_step = profile.streak_step * GameState.cot.streak_mul
	packet.streak_cap = profile.streak_cap
	packet.inflict_overheat = GameState.cot.inflict_overheat
	packet.from_player = true
	return packet

func _shot_damage(profile: AttackProfile) -> float:
	var stats := AffixSystem.resolved()
	var quant: Dictionary = AffixSystem.quant_profile(stats.quant_precision)
	return config.base_damage * profile.damage_scale * float(quant["damage_mul"]) * GameState.cot.damage_mul

func _interval(profile: AttackProfile) -> float:
	var stats := AffixSystem.resolved()
	var quant: Dictionary = AffixSystem.quant_profile(stats.quant_precision)
	var cold := 1.45 if _is_cold() else 1.0
	var interval := config.base_fire_interval * profile.fire_interval_scale * float(quant["energy_mul"]) * cold
	var rate := maxf(0.2, stats.throughput * GameState.cot.fire_rate_mul)
	return interval / rate

func _streak_multiplier(target_id: int, step: float, cap: float) -> float:
	if step <= 0.0:
		return 1.0
	if target_id == _streak_target:
		_streak += 1
	else:
		_streak_target = target_id
		_streak = 1
	_streak_timer = 0.55
	return minf(cap, 1.0 + step * float(_streak - 1))

func _is_cold() -> bool:
	return GameState.player_status != null and GameState.player_status.has(StatusEffectDef.Kind.COLD_START)
