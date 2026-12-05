class_name StatBlock
extends Resource

## 四维基础数值。
## 上下文容量 = 生命上限。
## 算力/吞吐率 = 射速与清洗速度。
## 量化精度 = 威力，对照散射与能耗。
## 显存带宽 = 移速与思考链长度。

@export var context_capacity: float = 100.0
@export var throughput: float = 1.0
@export var quant_precision: float = 0.62
@export var memory_bandwidth: float = 1.0

func clone() -> StatBlock:
	var copy := StatBlock.new()
	copy.context_capacity = context_capacity
	copy.throughput = throughput
	copy.quant_precision = quant_precision
	copy.memory_bandwidth = memory_bandwidth
	return copy

func accumulate(other: StatBlock) -> void:
	if other == null:
		return
	context_capacity += other.context_capacity
	throughput += other.throughput
	quant_precision += other.quant_precision
	memory_bandwidth += other.memory_bandwidth

func sanitized() -> StatBlock:
	var copy := clone()
	copy.context_capacity = maxf(copy.context_capacity, 20.0)
	copy.throughput = maxf(copy.throughput, 0.25)
	copy.quant_precision = clampf(copy.quant_precision, 0.15, 1.35)
	copy.memory_bandwidth = maxf(copy.memory_bandwidth, 0.35)
	return copy
