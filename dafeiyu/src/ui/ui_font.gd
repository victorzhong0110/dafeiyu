extends Node

var font: Font

func _ready() -> void:
	font = _load_font()

func _load_font() -> Font:
	var path := "res://assets/fonts/NotoSansSC-Subset.otf"
	if ResourceLoader.exists(path):
		var loaded: Variant = load(path)
		if loaded is Font:
			return loaded
	var system := SystemFont.new()
	system.font_names = PackedStringArray([
		"PingFang SC",
		"Hiragino Sans GB",
		"Heiti SC",
		"Songti SC",
		"Arial Unicode MS",
	])
	return system
