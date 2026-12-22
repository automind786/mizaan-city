extends RefCounted

const PATH := "user://mizaan_save.json"
const DEFAULTS := {"energy": 100, "coins": 0, "xp": 0, "mission": 0}

static func load_game() -> Dictionary:
	var data := DEFAULTS.duplicate()
	if not FileAccess.file_exists(PATH):
		return data
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		push_warning("Save file kharab hai, default se start.")
		return data
	for key: String in DEFAULTS:
		var value: Variant = parsed.get(key)
		if value is float or value is int:
			data[key] = maxi(0, int(value))
	return data

static func save_game(data: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Save fail: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))
	file.close()
