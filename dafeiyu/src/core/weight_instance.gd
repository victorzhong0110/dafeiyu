class_name WeightInstance
extends RefCounted

var uid: int
var definition: WeightDef
var mounted: bool = false

func _init(next_uid: int = 0, next_definition: WeightDef = null) -> void:
	uid = next_uid
	definition = next_definition
