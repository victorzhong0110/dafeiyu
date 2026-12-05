class_name ContextCompression
extends RefCounted

## 上下文压缩。主线直接拒绝。
## 无尽模式只有外部注册了 handler 才介入濒死结算，灰盒本身不写回复公式。

static var handler: Callable = Callable()

static func set_handler(next: Callable) -> void:
	handler = next

static func clear_handler() -> void:
	handler = Callable()

static func try_apply(hp: float, max_hp: float, incoming: float) -> Dictionary:
	var denied := {
		"applied": false,
		"heal": 0.0,
	}
	if GameState.mode != GameMode.Id.ENDLESS or not handler.is_valid():
		return denied
	var result: Variant = handler.call(hp, max_hp, incoming)
	if typeof(result) != TYPE_DICTIONARY:
		return denied
	return result
