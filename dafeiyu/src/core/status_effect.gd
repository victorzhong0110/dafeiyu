class_name StatusEffectDef
extends Resource

## 敌人状态与自身状态的数据定义。
## implemented = false 的条目可以挂上并显示，数值效果留给后续章节。

enum Kind {
	OVERHEAT,
	HALLUCINATION,
	PROMPT_INJECTION,
	DEAD_LOOP,
	HIGH_LATENCY,
	ALIGNMENT_LOCK,
	COT_ACTIVE,
	OVERFIT,
	OOM,
	COLD_START,
	CONTEXT_COMPRESSION,
}

@export var kind: Kind = Kind.OVERHEAT
@export var display_name: String = ""
@export var duration: float = 1.0
@export var magnitude: float = 1.0
@export var implemented: bool = false
@export var note: String = ""
