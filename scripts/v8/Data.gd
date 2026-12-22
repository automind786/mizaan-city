extends RefCounted
const PATH: String = "user://mizaan_v8_save.json"
const OLD_PATH: String = "user://mizaan_save.json"
const NAMES: Array[String] = ["PARK","WORKSHOP","BANK","MARKET","LIBRARY","CAFE","GYM","TECH_HUB","HOME","CLINIC","SCHOOL","STADIUM"]
const POS: Array[Vector2] = [Vector2(390,520),Vector2(1300,520),Vector2(2210,520),Vector2(390,1450),Vector2(2210,1450),Vector2(390,2380),Vector2(1300,2380),Vector2(2210,2380),Vector2(390,3250),Vector2(1050,3250),Vector2(1750,3250),Vector2(2210,3250)]
const COL: Array[Color] = [Color("4caf50"),Color("d98841"),Color("5c7cbd"),Color("e05a6f"),Color("8e6bb8"),Color("a9745b"),Color("e0a526"),Color("1fa6a0"),Color("d5a66c"),Color("55a9b8"),Color("6d8bc7"),Color("d36d9a")]
const MISSIONS: Array[Array] = [
[0,"Park mein mindful walk karo"],[1,"Workshop mein cycle ki chain check karo"],[2,"Bank mein weekly budget banao"],[3,"Market se healthy groceries chuno"],[4,"Library mein 10 pages padho"],[5,"Cafe mein gratitude journal likho"],[6,"Gym mein warm-up aur stretching karo"],[7,"Tech Hub mein ek coding function banao"],[8,"Home par room organize karo"],[9,"Clinic mein wellness check seekho"],[10,"School mein maths ka quick lesson lo"],[11,"Stadium mein running challenge complete karo"],
[0,"Park mein paudhe ko paani do"],[1,"Ek household item repair karna seekho"],[2,"Savings goal likho"],[3,"Fresh fruit aur sabzi compare karo"],[4,"Naya English word seekho"],[5,"Paani break aur healthy snack lo"],[6,"20 squats safe form mein karo"],[7,"Code ka ek bug solve karo"],[8,"Kal ka study plan banao"],[9,"Healthy sleep routine samjho"],[10,"Science ka ek concept revise karo"],[11,"Stadium ka brisk-walk lap lagao"],
[0,"Park clean-up mein help karo"],[1,"Tools ko sahi tarah arrange karo"],[2,"Kharchon ki list banao"],[3,"Affordable meal plan banao"],[4,"Kisi dost ko padhai mein help karo"],[5,"Kisi ko sincerely thank you bolo"],[6,"Fitness progress note karo"],[7,"Mini app ka UI sketch banao"],[8,"Family ke saath quality time bitao"],[9,"First-aid basics padho"],[10,"Ek skill lesson complete karo"]]
static func defaults() -> Dictionary:
 return {"energy":100,"hunger":85,"mood":70,"health":100,"coins":0,"bank":0,"xp":0,"mission":0,"muted":false,"total_missions_done":0,"best_coins":0,"day_streak":0,"last_day":"","day":1,"up_speed":0,"up_energy":0,"up_xp":0,"gym":0,"library_done":0,"gym_done":0,"fitness":0,"outfit":0,"earned_today":0,"bonus_day":0}
static func load_save() -> Dictionary:
 var d: Dictionary = defaults()
 var path: String = PATH if FileAccess.file_exists(PATH) else OLD_PATH
 if not FileAccess.file_exists(path): return d
 var j: JSON = JSON.new()
 if j.parse(FileAccess.get_file_as_string(path)) != OK or not (j.data is Dictionary): return d
 var old: Dictionary = j.data
 for k: String in d.keys():
  if old.has(k):
   var v: Variant = old[k]
   if d[k] is int and (v is int or v is float): d[k] = int(v)
   elif d[k] is bool and v is bool: d[k] = v
   elif d[k] is String: d[k] = str(v)
 # Legacy keys migrate without dropping progress.
 for k: String in ["energy","coins","xp","mission","mood","muted","total_missions_done","best_coins","day_streak","last_day"]:
  if old.has(k): d[k] = old[k]
 d["energy"] = clampi(int(d["energy"]),0,100+int(d["up_energy"])*20)
 d["hunger"] = clampi(int(d["hunger"]),0,100)
 d["mood"] = clampi(int(d["mood"]),0,100)
 return d
static func save(d: Dictionary) -> void:
 var f: FileAccess = FileAccess.open(PATH,FileAccess.WRITE)
 if f != null: f.store_string(JSON.stringify(d))
