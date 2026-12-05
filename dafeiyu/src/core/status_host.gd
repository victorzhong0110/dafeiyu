class_name StatusHost
extends Node

signal status_changed

var _active: Dictionary = {}

func _process(delta: float) -> void:
	if _active.is_empty():
		return
	var expired: Array[int] = []
	for key in _active.keys():
		_active[key]["remain"] = float(_active[key]["remain"]) - delta
		if float(_active[key]["remain"]) <= 0.0:
			expired.append(int(key))
	if expired.is_empty():
		return
	for key in expired:
		_active.erase(key)
	status_changed.emit()

func apply(effect: StatusEffectDef) -> void:
	if effect == null:
		return
	_active[int(effect.kind)] = {
		"remain": effect.duration,
		"magnitude": effect.magnitude,
		"def": effect,
	}
	status_changed.emit()

func clear_kind(kind: StatusEffectDef.Kind) -> void:
	if _active.erase(int(kind)):
		status_changed.emit()

func has(kind: StatusEffectDef.Kind) -> bool:
	return _active.has(int(kind))

func magnitude(kind: StatusEffectDef.Kind) -> float:
	if not _active.has(int(kind)):
		return 0.0
	return float(_active[kind]["magnitude"])

func labels() -> PackedStringArray:
	var names := PackedStringArray()
	for key in _active.keys():
		var effect: StatusEffectDef = _active[key]["def"]
		if effect != null and effect.display_name != "":
			names.append(effect.display_name)
	return names
