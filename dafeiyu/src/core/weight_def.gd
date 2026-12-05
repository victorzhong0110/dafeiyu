class_name WeightDef
extends Resource

## 清洗后的权重。可挂上武器（永久小幅），也可排进思考链（短时爆发）。

enum CotAction {
	NONE,
	HEAL,
	FIRE_RATE,
	PRECISION_BURST,
	SPEED_BURST,
	FORCE_ATTACK,
	INFLICT_OVERHEAT,
	GROK_DISTILL,
}

@export var id: String = ""
@export var display_name: String = ""
@export var stat_delta: StatBlock
@export var in_clean_pool: bool = true
@export var cot_action: CotAction = CotAction.NONE
@export var cot_attack: AttackProfile.Id = AttackProfile.Id.AUTOREGRESSIVE
@export var cot_duration: float = 1.3
@export var cot_magnitude: float = 1.0
@export var grok_damage_bonus: float = 0.0
@export var clean_speed_bonus: float = 0.0
@export var blurb: String = ""
