class_name BattlefieldConfig
extends Resource

@export var arena_size: Vector2 = Vector2(2400, 1600)
@export var player_spawn: Vector2 = Vector2(0, 90)
@export var colossus_spawn: Vector2 = Vector2(0, -50)
@export var boss_spawn: Vector2 = Vector2(0, -300)
@export var power_spawn: Vector2 = Vector2(-360, -150)
@export var cooling_spawn: Vector2 = Vector2(360, -150)
@export var switch_spawn: Vector2 = Vector2(0, 320)
@export var spawn_interval: float = 1.9
@export var spawn_batch: int = 2
@export var max_bots: int = 14
@export var power_up_spawn_scale: float = 1.0
@export var power_down_spawn_scale: float = 2.5
@export var power_down_attack_scale: float = 1.8
@export var overheat_buildup: float = 3.0
@export var overheat_stall: float = 2.4
@export var flank_radius: float = 200.0
@export var volley_interval: float = 1.45
@export var noise_per_weight: float = 6.0
@export var clean_rate: float = 1.25
@export var active_clean_chunk: float = 3.0
@export var active_clean_cooldown: float = 0.4
@export var residual_bots: int = 8
