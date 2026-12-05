class_name ContentCatalog
extends RefCounted

## 第一章数据登记。新章节另加 battlefield、敌人与权重资源后，在这里挂路径。
## 无尽模式的 Harness、dsh、上下文压缩不进这张表。

const CHAPTER := "res://data/chapter_grok.tres"
const LOADOUT := "res://data/loadout_default.tres"
const BATTLEFIELD := "res://data/battlefield_chapter1.tres"
const BOT := "res://data/enemies/grok_bot.tres"
const COLOSSUS := "res://data/enemies/colossus.tres"
const BOSS := "res://data/enemies/grok_boss.tres"

const NODES: PackedStringArray = [
	"res://data/nodes/power.tres",
	"res://data/nodes/cooling.tres",
	"res://data/nodes/switch.tres",
]

const WEIGHTS: PackedStringArray = [
	"res://data/weights/context_patch.tres",
	"res://data/weights/throughput_core.tres",
	"res://data/weights/quant_chip.tres",
	"res://data/weights/bandwidth_bus.tres",
	"res://data/weights/overheat_inject.tres",
	"res://data/weights/multi_spread.tres",
	"res://data/weights/attention_lock.tres",
	"res://data/weights/autoregressive_deep.tres",
	"res://data/weights/grok_cot_core.tres",
]

const STATUSES: PackedStringArray = [
	"res://data/status/overheat.tres",
	"res://data/status/hallucination.tres",
	"res://data/status/prompt_injection.tres",
	"res://data/status/dead_loop.tres",
	"res://data/status/high_latency.tres",
	"res://data/status/alignment_lock.tres",
	"res://data/status/cot_active.tres",
	"res://data/status/overfit.tres",
	"res://data/status/oom.tres",
	"res://data/status/cold_start.tres",
	"res://data/status/context_compression.tres",
]
