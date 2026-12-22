extends RefCounted
class_name MizaanV6Data

const PATH: String = "user://mizaan_city_save.cfg"
const VERSION: int = 6

static func defaults() -> Dictionary:
	return {"version": VERSION, "day": 1, "minute": 510, "coins": 150, "bank": 0, "xp": 0, "level": 1, "energy": 100.0, "hunger": 100.0, "mood": 75.0, "max_stamina": 100.0, "weather": "Sunny", "interest_day": 1, "sound": true}

static func load_data() -> Dictionary:
	var data: Dictionary = defaults()
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return data
	data["day"] = maxi(1, int(cfg.get_value("player", "day", 1)))
	data["minute"] = clampi(int(cfg.get_value("player", "minute", 510)), 0, 1439)
	data["coins"] = maxi(0, int(cfg.get_value("player", "coins", 150)))
	data["bank"] = maxi(0, int(cfg.get_value("bank", "balance", 0)))
	data["xp"] = maxi(0, int(cfg.get_value("player", "xp", 0)))
	data["level"] = maxi(1, int(cfg.get_value("player", "level", 1)))
	data["energy"] = clampf(float(cfg.get_value("needs", "energy", 100.0)), 0.0, 200.0)
	data["hunger"] = clampf(float(cfg.get_value("needs", "hunger", 100.0)), 0.0, 100.0)
	data["mood"] = clampf(float(cfg.get_value("needs", "mood", 75.0)), 0.0, 100.0)
	data["max_stamina"] = clampf(float(cfg.get_value("needs", "max_stamina", 100.0)), 100.0, 200.0)
	data["weather"] = str(cfg.get_value("world", "weather", "Sunny"))
	data["interest_day"] = maxi(1, int(cfg.get_value("bank", "interest_day", data["day"])))
	data["sound"] = bool(cfg.get_value("settings", "sound", true))
	# v5 -> v6 migration is additive: legacy coins, XP and day are preserved.
	data["version"] = VERSION
	return data

static func save_data(data: Dictionary) -> Error:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("meta", "version", VERSION)
	cfg.set_value("player", "day", int(data.get("day", 1)))
	cfg.set_value("player", "minute", int(data.get("minute", 510)))
	cfg.set_value("player", "coins", int(data.get("coins", 0)))
	cfg.set_value("player", "xp", int(data.get("xp", 0)))
	cfg.set_value("player", "level", int(data.get("level", 1)))
	cfg.set_value("needs", "energy", float(data.get("energy", 100.0)))
	cfg.set_value("needs", "hunger", float(data.get("hunger", 100.0)))
	cfg.set_value("needs", "mood", float(data.get("mood", 75.0)))
	cfg.set_value("needs", "max_stamina", float(data.get("max_stamina", 100.0)))
	cfg.set_value("bank", "balance", int(data.get("bank", 0)))
	cfg.set_value("bank", "interest_day", int(data.get("interest_day", 1)))
	cfg.set_value("world", "weather", str(data.get("weather", "Sunny")))
	cfg.set_value("settings", "sound", bool(data.get("sound", true)))
	return cfg.save(PATH)
