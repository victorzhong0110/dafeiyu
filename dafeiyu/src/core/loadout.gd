class_name Loadout
extends Resource

## 局外改装。局内不更换武器，只读取这一份配置。

@export var display_name: String = "局外默认改装"
@export var weapon: WeaponConfig
@export var base_stats: StatBlock
@export var default_attack: AttackProfile.Id = AttackProfile.Id.AUTOREGRESSIVE
