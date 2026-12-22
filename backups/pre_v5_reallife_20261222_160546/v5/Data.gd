extends RefCounted
const PATH: String = "user://mizaan_save.json"
const NAMES: Array[String] = ["PARK","WORKSHOP","BANK","MARKET","LIBRARY","CAFE","GYM","TECH_HUB"]
const POS: Array[Vector2] = [Vector2(360,520),Vector2(1080,520),Vector2(1800,520),Vector2(360,1400),Vector2(1800,1400),Vector2(360,2280),Vector2(1080,2280),Vector2(1800,2280)]
const COL: Array[Color] = [Color("4caf50"),Color("d98841"),Color("5c7cbd"),Color("e05a6f"),Color("8e6bb8"),Color("a9745b"),Color("e0a526"),Color("1fa6a0")]
# [place index, mission]
const MISSIONS: Array[Array] = [
[0,"Park mein 5 minute gehri saans lo"],[1,"Workshop mein kursi theek karna seekho"],[2,"Bank mein bachat ka plan banao"],
[3,"Market se taazi sabzi chuno"],[4,"Library mein 10 page padho"],[5,"Cafe mein dost ki baat dhyan se suno"],
[6,"Gym mein warm-up karo"],[7,"Tech Hub mein pehla loop likho"],[0,"Park ka kachra saaf karo"],
[1,"Ek tooti cheez ki marammat karo"],[2,"Hafte ka budget likho"],[3,"Dukandaar ke saath hisaab jodo"],
[4,"Ek naya shabd yaad karo"],[5,"Kisi ko shukriya bolo"],[6,"20 squats sahi tareeke se karo"],
[7,"Code ka ek bug dhundo"],[0,"Ek paudha lagao"],[1,"Lakdi ka chhota shelf banao"],
[2,"Zaroorat aur shauk ki list banao"],[4,"Kisi bachche ko kahani sunao"],[5,"Apne din ke 3 achhe pal likho"],
[6,"Stretching se din khatam karo"],[7,"Ek function banao"],[3,"Kisi buzurg ka saamaan uthao"],[7,"Apna mini game test karo"]]

static func defaults() -> Dictionary:
	return {"energy":100,"coins":0,"xp":0,"mission":0,"mood":70,"muted":false,"total_missions_done":0,"best_coins":0,"day_streak":0,"last_day":"","up_speed":0,"up_energy":0,"up_xp":0,"gym":0,"library_done":0,"gym_done":0}

static func load_save() -> Dictionary:
	var d: Dictionary = defaults()
	if not FileAccess.file_exists(PATH):
		return d
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK or not (json.data is Dictionary):
		return d
	var old: Dictionary = json.data
	for k: String in d.keys():
		if not old.has(k):
			continue
		var v: Variant = old[k]
		if d[k] is int and (v is float or v is int):
			d[k] = int(v)
		elif d[k] is bool and v is bool:
			d[k] = v
		elif k == "last_day":
			d[k] = str(v)
	return d

static func save(d: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
