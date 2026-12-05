extends Node

const SLOW_SCALE := 0.07

var open := false
var running := false
var step_name := ""
var queue: Array[WeightInstance] = []
var _steps: Array[WeightInstance] = []
var _step_remain := 0.0

func reset() -> void:
	open = false
	running = false
	step_name = ""
	queue.clear()
	_steps.clear()
	_step_remain = 0.0
	Engine.time_scale = 1.0
	GameState.end_cot()
	GameEvents.cot_state_changed.emit()

func toggle() -> void:
	if running or GameState.hp <= 0.0:
		return
	if not GameState.cot_unlocked:
		GameEvents.banner.emit("思考链未解锁 · 击败 Grok，或按 F1")
		return
	if open:
		release()
	else:
		begin_pause()

func begin_pause() -> void:
	if running or GameState.hp <= 0.0:
		return
	open = true
	queue.clear()
	Engine.time_scale = SLOW_SCALE
	GameEvents.cot_state_changed.emit()
	GameEvents.banner.emit("思考链半暂停")

func cancel() -> void:
	if running:
		return
	open = false
	queue.clear()
	Engine.time_scale = 1.0
	GameEvents.cot_state_changed.emit()

func clear_queue() -> void:
	if not open:
		return
	queue.clear()
	GameEvents.cot_state_changed.emit()

func pop() -> void:
	if not open or queue.is_empty():
		return
	queue.pop_back()
	GameEvents.cot_state_changed.emit()

func enqueue(inst: WeightInstance) -> bool:
	if not open or inst == null or inst.definition == null:
		return false
	if inst.mounted:
		GameEvents.banner.emit("已挂上武器的权重要先卸下")
		return false
	if _contains(inst.uid):
		return false
	if queue.size() >= GameState.cot_slot_count():
		GameEvents.banner.emit("思考链长度已满")
		return false
	queue.append(inst)
	GameEvents.cot_state_changed.emit()
	return true

func enqueue_uid(uid: int) -> bool:
	return enqueue(GameState.find_weight_instance(uid))

func release() -> void:
	if running:
		return
	open = false
	Engine.time_scale = 1.0
	GameEvents.cot_state_changed.emit()
	if queue.is_empty():
		return
	_steps.clear()
	for inst in queue:
		_steps.append(inst)
	queue.clear()
	running = true
	_step_remain = 0.0
	var total := 0.0
	for inst in _steps:
		total += inst.definition.cot_duration
	GameState.begin_cot(total)
	GameEvents.cot_state_changed.emit()

func _process(delta: float) -> void:
	if not running:
		return
	if _step_remain <= 0.0:
		_advance()
		if not running:
			return
	_step_remain -= delta
	if _step_remain <= 0.0:
		GameState.restore_cot_base()
		step_name = ""

func _advance() -> void:
	GameState.restore_cot_base()
	if _steps.is_empty():
		_finish()
		return
	var inst: WeightInstance = _steps.pop_front()
	if inst == null or inst.definition == null:
		return
	_step_remain = inst.definition.cot_duration
	step_name = inst.definition.display_name
	GameState.apply_cot_step(inst.definition)
	GameEvents.banner.emit("思考链 · %s" % step_name)
	GameEvents.cot_state_changed.emit()

func _finish() -> void:
	running = false
	step_name = ""
	_step_remain = 0.0
	GameState.end_cot()
	GameEvents.cot_state_changed.emit()
	GameEvents.banner.emit("思考链结束")

func _contains(uid: int) -> bool:
	for inst in queue:
		if inst.uid == uid:
			return true
	return false

func queued(uid: int) -> bool:
	return _contains(uid)
