class_name DshBus
extends Node

## 我方 dsh 组装口。只有无尽模式能 install。

signal plugin_installed(plugin: DshPlugin)

var plugins: Array[DshPlugin] = []

func install(plugin: DshPlugin) -> bool:
	if plugin == null or GameState.mode != GameMode.Id.ENDLESS:
		return false
	plugins.append(plugin)
	plugin_installed.emit(plugin)
	return true

func clear() -> void:
	plugins.clear()
