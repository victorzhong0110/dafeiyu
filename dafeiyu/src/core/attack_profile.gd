class_name AttackProfile
extends Resource

## 挂在同一把武器上的弹道规则，不是另一把枪。

enum Id {
	AUTOREGRESSIVE,
	MULTI_HEAD,
	ATTENTION,
}

@export var id: Id = Id.AUTOREGRESSIVE
@export var display_name: String = "自回归连射"
@export var pellets: int = 1
@export var spread_degrees: float = 1.0
@export var damage_scale: float = 1.0
@export var fire_interval_scale: float = 1.0
@export var projectile_speed: float = 780.0
@export var pierce: int = 0
@export var armor_pierce: float = 0.0
@export var streak_step: float = 0.0
@export var streak_cap: float = 1.0
@export var lifetime: float = 0.8
@export var structure_bonus: float = 0.0
## 大于 0 时改为穿透射线，而不是飞行弹体。后续攻击类型可直接复用。
@export var beam_range: float = 0.0
@export var projectile_length: float = 12.0
@export var color: Color = Color(1, 0.92, 0.55)
