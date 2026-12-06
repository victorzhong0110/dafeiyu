extends RefCounted
const Vector = preload("res://scripts/stats/vector.gd")
var rounds := PackedStringArray()
var start_total := 0.0
var start_self := 0.0
var spent := 0.0
var preference := {}

func enabled() -> bool:
	return not rounds.is_empty()

func fraction() -> float:
	return minf(0.30, 0.10 + (start_self / start_total if start_total > 0 else 0.0))

func available() -> float:
	return maxf(0.0, start_total * fraction() - spent)

func start(event: String, stats: Dictionary) -> bool:
	if event.is_empty() or rounds.has(event):
		return false
	rounds.append(event)
	start_total = Vector.total(stats)
	start_self = stats["自我改进能力"]
	spent = 0
	return true

func cost(current: Dictionary, proposed: Dictionary) -> float:
	if not enabled() or not Vector.valid(proposed) or absf(Vector.total(current) - Vector.total(proposed)) > 0.000001:
		return -1
	var moved := 0.0
	for key in current:
		moved += maxf(0.0, current[key] - proposed[key])
	return moved if moved <= available() + 0.000001 else -1.0

func commit(stats: Dictionary, proposed: Dictionary) -> bool:
	var moved := cost(stats, proposed)
	if moved < 0:
		return false
	spent += moved
	stats.merge(proposed, true)
	return true

func set_preference(weights: Dictionary) -> bool:
	if not enabled() or (not weights.is_empty() and (not Vector.valid(weights) or Vector.total(weights) <= 0)):
		return false
	preference = weights.duplicate()
	return true

func earn(stats: Dictionary, teacher: Dictionary) -> void:
	var share := fraction() if enabled() and not preference.is_empty() else 0.0
	var amount := Vector.total(teacher)
	var weight := Vector.total(preference)
	for key in stats:
		var preferred := float(preference.get(key, 0.0)) / weight if weight > 0 else 0.0
		stats[key] += float(teacher.get(key, 0.0)) * (1.0 - share) + amount * share * preferred

func snapshot() -> Dictionary:
	return {"rounds":rounds.duplicate(), "total":start_total, "self":start_self, "spent":spent, "future":preference.duplicate()}

func restore(d: Dictionary) -> bool:
	if typeof(d.get("rounds")) != TYPE_PACKED_STRING_ARRAY or typeof(d.get("future")) != TYPE_DICTIONARY:
		return false
	for key in ["total", "self", "spent"]:
		if typeof(d.get(key)) != TYPE_FLOAT or not is_finite(d[key]) or d[key] < 0:
			return false
	if d.self > d.total or d.spent > d.total * minf(0.3, 0.1 + d.self / maxf(d.total, 0.000001)) + 0.000001:
		return false
	if not d.future.is_empty() and (not Vector.valid(d.future) or Vector.total(d.future) <= 0):
		return false
	rounds = d.rounds.duplicate()
	start_total = d.total
	start_self = d.self
	spent = d.spent
	preference = d.future.duplicate()
	return true
