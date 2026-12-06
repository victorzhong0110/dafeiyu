extends RefCounted
## Each packet keeps its stable location and remaining quantity, including after settlement.
var entries := {}

func place(id: String, at: Vector2, qty: int) -> void:
	if qty > 0 and not entries.has(id):
		entries[id] = {"at":at, "qty":qty}

func amount(id: String) -> int:
	return entries[id].qty if entries.has(id) else 0

func total() -> int:
	var qty := 0
	for packet in entries.values():
		qty += int(packet.qty)
	return qty

func take(id: String, limit: int) -> int:
	if not entries.has(id):
		return 0
	var qty := mini(amount(id), maxi(0,limit))
	entries[id].qty -= qty
	return qty

func settle_all() -> int:
	var qty := total()
	for packet in entries.values():
		packet.qty = 0
	return qty

func restore(data: Dictionary) -> bool:
	for id in data:
		var item = data[id]
		if typeof(id) != TYPE_STRING or not item is Dictionary:
			return false
		if typeof(item.get("at")) != TYPE_VECTOR2 or not item.at.is_finite() or typeof(item.get("qty")) != TYPE_INT or item.qty < 0:
			return false
	entries = data.duplicate(true)
	return true
