class_name ChapterHook
extends Resource

## 章节过渡口。灰盒只实装 Grok。next_implemented 为 false 时，通关只发信号，不加载下一章。

@export var chapter_id: String = "grok"
@export var display_name: String = "第一章 · Grok"
@export var next_chapter_id: String = "gemini"
@export var next_implemented: bool = false
@export var note: String = ""
