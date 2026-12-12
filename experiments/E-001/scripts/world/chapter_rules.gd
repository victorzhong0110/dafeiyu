extends RefCounted
## Stable hooks for chapter scripts. Only world outcomes live in a save.
enum Mode { MainStory, EndlessMode }
const NODES := ["relay", "power", "cooling"]
var cleared: Array = []
var delegated: Array = []
var constellation := {}
var mode := Mode.MainStory
var harness: Callable
var dsh: Callable
var compression: Callable

func mark(id: String) -> bool:
	if cleared.has(id):
		return false
	cleared.append(id)
	return true

func colossus_offline() -> bool:
	for id in NODES:
		if not cleared.has(id):
			return false
	return true

func delegate(wave: Array, source: String) -> void:
	for target in wave:
		if not delegated.has(target):
			delegated.append(target)
			if not constellation.has(source):
				constellation[source] = []
			constellation[source].append(target)

func cut_source(source: String) -> void:
	constellation.erase(source)

func personal_yield(target: String) -> bool:
	return not delegated.has(target)

static func guard_break(in_window: bool, committed_attack: bool) -> bool:
	return in_window and committed_attack

static func gate_result(in_window: bool, attacked: bool, time_expired: bool) -> String:
	if guard_break(in_window, attacked):
		return "breached"
	return "held" if time_expired else "guarding"

static func scan(position: Vector2, service_area: Rect2, red: bool, firing: bool) -> String:
	if not service_area.has_point(position):
		return "outside"
	return "red" if red and firing else "clear"

func set_mode(next: Mode) -> bool:
	if next == Mode.EndlessMode and not cleared.has("claude_victory"):
		return false
	mode = next
	return true

func run_extension(slot: String, context: Dictionary) -> bool:
	if mode != Mode.EndlessMode:
		return false
	var hooks := {"harness":harness, "dsh":dsh, "compression":compression}
	var hook: Callable = hooks.get(slot, Callable())
	if not hook.is_valid():
		return false
	hook.call(context)
	return true

func snapshot() -> Dictionary:
	return {"cleared":cleared.duplicate(), "delegated":delegated.duplicate(), "constellation":constellation.duplicate(true), "mode":mode}

func restore(d: Dictionary) -> bool:
	if typeof(d.get("cleared")) != TYPE_ARRAY or typeof(d.get("delegated")) != TYPE_ARRAY or typeof(d.get("constellation")) != TYPE_DICTIONARY:
		return false
	for id in d.cleared + d.delegated:
		if typeof(id) != TYPE_STRING:
			return false
	for key in d.constellation:
		if typeof(key) != TYPE_STRING or typeof(d.constellation[key]) != TYPE_ARRAY:
			return false
		for node in d.constellation[key]:
			if typeof(node) != TYPE_STRING or not d.delegated.has(node):
				return false
	if d.get("mode") not in [Mode.MainStory, Mode.EndlessMode] or (d.mode == Mode.EndlessMode and not d.cleared.has("claude_victory")):
		return false
	cleared = d.cleared.duplicate()
	delegated = d.delegated.duplicate()
	constellation = d.constellation.duplicate(true)
	mode = d.mode
	return true
