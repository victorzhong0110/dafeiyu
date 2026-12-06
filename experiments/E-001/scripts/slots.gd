extends RefCounted
## Atomic single snapshot per slot: rewards, loot, position and world state travel together.
const State = preload("res://scripts/run_state.gd")
var directory: String

func _init(path: String = "user://slots"):
	directory = path

func path_for(slot: int) -> String:
	return directory.path_join("route-%d.save" % slot)

func load_into(slot: int, state: State) -> Error:
	var path := path_for(slot)
	if not FileAccess.file_exists(path):
		state.cleaning_unlocked = slot != 2
		return ERR_FILE_NOT_FOUND
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var data = file.get_var(false)
	if not data is Dictionary or not state.restore(data):
		return ERR_FILE_CORRUPT
	return OK

func save(slot: int, state: State) -> Error:
	var mkdir := DirAccess.make_dir_recursive_absolute(directory)
	if mkdir != OK:
		return mkdir
	var path := path_for(slot)
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(state.snapshot())
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return result
	return DirAccess.rename_absolute(tmp, path)
