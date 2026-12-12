extends Resource

@export var grok_growth: Dictionary = {"参数规模": 3, "算力吞吐": 4, "显存带宽": 3}
@export var packet_sizes := PackedInt32Array([6, 4])
@export var bag_capacity := 6
@export var module_cost := 6
@export var bot_health := 5
@export var relay_health := 4
@export var player_health := 100
@export var base_speed := 260.0
@export var shot_range := 335.0
@export var base_cooldown := 0.33
@export var warning_time := 0.85
@export var beam_damage := 24
@export var hazard_damage := 34
