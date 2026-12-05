extends Node

signal run_reset
signal hp_changed(current: float, maximum: float)
signal noise_changed(noise: float, progress: float)
signal weight_minted(weight: WeightInstance)
signal weight_mount_changed
signal stats_changed
signal node_destroyed(role: EngineeringNodeDef.Role)
signal all_nodes_down
signal colossus_paralyzed
signal boss_activated
signal boss_defeated
signal chapter_cleared(next_chapter_id: String)
signal cot_unlock_changed(unlocked: bool)
signal mode_changed(mode: GameMode.Id)
signal banner(text: String)
signal player_died
signal cot_state_changed
