extends RefCounted
signal changed
var editing := false
var running := false
var queue: Array[String] = []
var capacity := 0
var palette := PackedStringArray()
var cadence := 0.0
var wait := 0.0
var previous_scale := 1.0

func begin(unlocked: bool, owned: PackedStringArray, slots: int, interval: float) -> bool:
	if not unlocked or editing or running:
		return false
	palette = owned.duplicate()
	capacity = slots
	cadence = interval
	queue.clear()
	previous_scale = Engine.time_scale
	Engine.time_scale = previous_scale * 0.15
	editing = true
	changed.emit()
	return true

func append(id: String) -> bool:
	if not editing or not palette.has(id) or queue.size() >= capacity:
		return false
	queue.append(id)
	changed.emit()
	return true

func undo() -> void:
	if editing and not queue.is_empty():
		queue.pop_back()
		changed.emit()

func release() -> void:
	if not editing:
		return
	Engine.time_scale = previous_scale
	editing = false
	running = not queue.is_empty()
	wait = 0.0
	changed.emit()

func tick(delta: float, dispatch: Callable) -> void:
	if not running:
		return
	wait -= delta
	if wait <= 0 and dispatch.call(queue[0]):
		queue.pop_front()
		wait = cadence
		running = not queue.is_empty()
		changed.emit()

func cancel() -> void:
	if editing:
		Engine.time_scale = previous_scale
	editing = false
	running = false
	queue.clear()
	changed.emit()
