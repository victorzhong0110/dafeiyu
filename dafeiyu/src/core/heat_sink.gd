class_name HeatSink
extends Node2D

## 散热节点在场时压制热量。节点破坏后，持续交战会叠到过热降频。
## 思考链的「过热注入」走 force_stall，不看散热节点。

var heat: float = 0.0
var _status: StatusHost

func bind(status: StatusHost) -> void:
	_status = status

func can_attack() -> bool:
	return _status == null or not _status.has(StatusEffectDef.Kind.OVERHEAT)

func ratio() -> float:
	if GameState.battlefield == null:
		return 0.0
	var cap := maxf(GameState.battlefield.overheat_buildup, 0.1)
	return clampf(heat / cap, 0.0, 1.0)

func notify_combat(delta: float, in_combat: bool) -> void:
	if GameState.battlefield == null or not can_attack():
		return
	if GameState.is_node_up(EngineeringNodeDef.Role.COOLING):
		heat = maxf(0.0, heat - delta)
		return
	if in_combat:
		heat += delta
	else:
		heat = maxf(0.0, heat - delta)
	if heat < GameState.battlefield.overheat_buildup:
		return
	heat = 0.0
	force_stall(GameState.battlefield.overheat_stall)
	Floater.spawn(global_position, "过热降频", Color(0.55, 0.82, 1))

func force_stall(duration: float) -> void:
	var effect := GameState.status_effect(StatusEffectDef.Kind.OVERHEAT)
	if effect == null or _status == null:
		return
	var live := effect.duplicate() as StatusEffectDef
	if live == null:
		return
	live.duration = duration
	_status.apply(live)
	heat = 0.0
