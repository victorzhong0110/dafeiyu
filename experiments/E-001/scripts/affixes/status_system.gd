extends RefCounted
signal changed(id: String, present: bool)
var definitions: Dictionary
var remaining := {}

func _init(entries: Dictionary) -> void:
	definitions = entries

func apply(id: String) -> bool:
	if not definitions.has(id):
		return false
	remaining[id] = float(definitions[id].duration)
	changed.emit(id, true)
	return true

func remove(id: String) -> void:
	if remaining.erase(id):
		changed.emit(id, false)

func clear() -> void:
	for id in remaining.keys():
		remove(id)

func tick(delta: float) -> void:
	for id in remaining.keys():
		remaining[id] -= delta
		if remaining[id] <= 0.0:
			remove(id)

func factor(key: String) -> float:
	var result := 1.0
	for id in remaining:
		result *= float(definitions[id].get(key, 1.0))
	return result

func aim_offset() -> float:
	var offset := 0.0
	for id in remaining:
		offset += float(definitions[id].get("aim_offset", 0.0))
	return offset
