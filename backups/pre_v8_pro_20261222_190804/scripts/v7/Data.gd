extends RefCounted
class_name MizaanV7Data

const SAVE_PATH: String = "user://mizaan_v7_save.json"
const LEGACY_PATH: String = "user://mizaan_save.json"
const PLACES: Array[String] = ["PARK","WORKSHOP","BANK","MARKET","LIBRARY","CAFE","GYM","TECH_HUB","HOME","CLINIC","SCHOOL","STADIUM"]
const POSITIONS: Array[Vector2] = [
	Vector2(320, 520), Vector2(1050, 520), Vector2(2150, 520), Vector2(2880, 520),
	Vector2(320, 1550), Vector2(1050, 1550), Vector2(2150, 1550), Vector2(2880, 1550),
	Vector2(320, 2650), Vector2(1050, 2650), Vector2(2150, 2650), Vector2(2880, 2650)
]
const COLORS: Array[Color] = [
	Color("4caf50"),Color("d98841"),Color("5c7cbd"),Color("e05a6f"),
	Color("8e6bb8"),Color("a9745b"),Color("e0a526"),Color("1fa6a0"),
	Color("8b6b50"),Color("d75b66"),Color("4b83c4"),Color("9b70c9")
]
const MISSIONS: Array[Array] = [
	[0,"Park mein 5 minute gehri saans lo"],[1,"Workshop mein ek chhoti cheez repair karna seekho"],
	[2,"Bank mein aaj ki bachat jama karo"],[3,"Market se taazi sabzi chuno"],
	[4,"Library mein 10 page padhkar naya shabd seekho"],[5,"Cafe mein kisi dost ki baat dhyan se suno"],
	[6,"Gym mein warm-up aur stretching karo"],[7,"Tech Hub mein apna pehla code loop likho"],
	[8,"Home par aaram karo aur nayi energy pao"],[9,"Clinic mein sehat ka check-up plan banao"],
	[10,"School mein ek naya lesson complete karo"],[11,"Stadium mein fitness challenge poora karo"],
	[0,"Park ka kachra saaf karke jagah sundar banao"],[1,"Workshop mein ek tool ka sahi istemal seekho"],
	[2,"Bank mein weekly budget taiyar karo"],[3,"Market mein dukandaar ke saath sahi hisaab jodo"],
	[4,"Library mein kisi ko kitaab suggest karo"],[5,"Cafe mein apne din ke teen achhe pal likho"],
	[6,"Gym mein 20 squats sahi posture se karo"],[7,"Tech Hub mein ek chhota function banao"],
	[8,"Home par apna room saaf aur organize karo"],[9,"Clinic mein healthy routine ki list banao"],
	[10,"School mein maths ka ek sawal solve karo"],[11,"Stadium mein 2 lap walk complete karo"],
	[0,"Park mein ek paudha lagao"],[1,"Workshop mein lakdi ka mini shelf plan karo"],
	[2,"Bank mein zaroorat aur shauk ka budget banao"],[3,"Market se healthy snack chuno"],
	[4,"Library mein kahani ka ek page zor se padho"],[5,"Cafe mein kisi ko shukriya bolo"],
	[6,"Gym mein balance exercise karo"],[7,"Tech Hub mein ek bug dhundo"],
	[8,"Home par jaldi so kar rest lo"],[9,"Clinic mein paani peene ka reminder set karo"],
	[10,"School mein ek creative drawing banao"]
]

static func defaults() -> Dictionary:
	return {"version":7,"day":1,"minute":510,"coins":150,"bank":0,"xp":0,"level":1,
		"energy":100.0,"hunger":100.0,"mood":75.0,"health":100.0,"fitness":0,"daily_earned":0,
		"weather":"Sunny","sound":true,"mission":0,"total_missions_done":0,
		"outfit":0,"interest_day":1,"up_speed":0,"up_energy":0,"up_xp":0,"day_streak":0,"best_coins":150,"last_day":"","library_done":0,"gym_done":0,"player_x":1600.0,"player_y":2100.0}

static func load_data() -> Dictionary:
	var d: Dictionary = defaults()
	var path: String = SAVE_PATH if FileAccess.file_exists(SAVE_PATH) else LEGACY_PATH
	if not FileAccess.file_exists(path):
		return d
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return d
	var old: Dictionary = parsed
	for key: String in d.keys():
		if old.has(key):
			d[key] = old[key]
	# Safe migration from v5 field names.
	if old.has("muted"):
		d["sound"] = not bool(old["muted"])
	if old.has("energy"):
		d["energy"] = float(old["energy"])
	if old.has("coins"):
		d["coins"] = int(old["coins"])
	if old.has("xp"):
		d["xp"] = int(old["xp"])
	if old.has("mood"):
		d["mood"] = float(old["mood"])
	for legacy_key: String in ["total_missions_done","best_coins","day_streak","last_day","up_speed","up_energy","up_xp","library_done","gym_done"]:
		if old.has(legacy_key):
			d[legacy_key] = old[legacy_key]
	d["version"] = 7
	d["day"] = maxi(1, int(d["day"]))
	d["minute"] = posmod(int(d["minute"]), 1440)
	d["energy"] = clampf(float(d["energy"]), 0.0, 150.0)
	d["hunger"] = clampf(float(d["hunger"]), 0.0, 100.0)
	d["mood"] = clampf(float(d["mood"]), 0.0, 100.0)
	d["health"] = clampf(float(d["health"]), 0.0, 100.0)
	return d

static func save_data(d: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(d, "\t"))
