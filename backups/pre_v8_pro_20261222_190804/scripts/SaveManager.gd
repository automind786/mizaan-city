extends RefCounted

const PATH := "user://mizaan_save.json"
const DEFAULTS: Dictionary = {
	"energy": 100, "coins": 0, "xp": 0, "mission": 0, "mood": 0, "muted": 0,
	"total_missions_done": 0, "best_coins": 0, "day_streak": 0, "last_day": 0,
}

static func load_game() -> Dictionary:
	var data: Dictionary = DEFAULTS.duplicate()
	if not FileAccess.file_exists(PATH):
		return data
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		return data
	var saved: Dictionary = parsed
	data.merge(saved, true)
	for key: String in DEFAULTS:
		var value: Variant = data[key]
		data[key] = maxi(0, int(value)) if value is float or value is int else DEFAULTS[key]
	return data

static func save_game(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Save fail")
		return
	file.store_string(JSON.stringify(data))
	file.close()

# Roz khelne par streak +1, gap hua to 1
static func update_streak(data: Dictionary) -> void:
	var date: Dictionary = Time.get_date_dict_from_system()
	var today: int = floori(Time.get_unix_time_from_datetime_dict(date) / 86400.0)
	var last: int = data["last_day"]
	if today <= last:
		return
	var streak: int = data["day_streak"]
	data["day_streak"] = streak + 1 if today == last + 1 else 1
	data["last_day"] = today
