class_name EngineeringNodeDef
extends Resource

enum Role {
	POWER,
	COOLING,
	SWITCH,
}

@export var role: Role = Role.POWER
@export var display_name: String = ""
@export var mark: String = ""
@export var max_hp: float = 140.0
@export var armor: float = 0.2
@export var color: Color = Color.WHITE
@export var effect_line: String = ""

static func role_key(role: Role) -> String:
	match role:
		Role.POWER:
			return "power"
		Role.COOLING:
			return "cooling"
		Role.SWITCH:
			return "switch"
		_:
			push_error("未知工程节点")
			return "power"
