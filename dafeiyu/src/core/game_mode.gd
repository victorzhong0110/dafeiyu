class_name GameMode
extends RefCounted

## 主线是纯 Chat 阶段。无尽模式是通关四位领袖之后的 Harness 阶段，本灰盒只留开关。

enum Id {
	MAIN_STORY,
	ENDLESS,
}

static func label(id: Id) -> String:
	match id:
		Id.MAIN_STORY:
			return "主线 · 纯 Chat"
		Id.ENDLESS:
			return "无尽 · Harness"
		_:
			push_error("未知对局模式")
			return "未知模式"
