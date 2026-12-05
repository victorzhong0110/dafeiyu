class_name HarnessSlot
extends Node

## 每个敌人身上的 Harness 槽。主线纯 Chat 拒绝装配。

signal harness_changed(component: HarnessComponent)

var component: HarnessComponent = null

func can_attach() -> bool:
	return GameState.mode == GameMode.Id.ENDLESS

func attach(next: HarnessComponent) -> bool:
	if next == null or not can_attach():
		return false
	component = next
	harness_changed.emit(component)
	return true

func clear() -> void:
	component = null
	harness_changed.emit(null)

func damage_multiplier() -> float:
	if component == null:
		return 1.0
	return component.damage_multiplier

func move_multiplier() -> float:
	if component == null:
		return 1.0
	return component.move_multiplier
