extends "res://scripts/plugins/PluginBase.gd"

const GOALS: Dictionary = {
	"shift": ["2 work shifts karo", 2],
	"eat": ["Khana khao", 1],
	"deposit": ["Bank mein deposit karo", 1],
}
var s: Dictionary = {"day": "", "count": {}, "done_day": "", "streak": 0, "shifts": 0, "saved": false, "best": 0}

func _ready() -> void:
	setup_ui(91)
	s = load_state("goals", s)
	var b: Button = make_button(root, "Goals", show_goals)
	b.position = Vector2(root.size.x - 122, root.size.y * 0.38 + 80)

func _new_day() -> void:
	if String(s["day"]) != today():
		s["day"] = today()
		s["count"] = {}

func _yesterday() -> String:
	var bias: int = int(Time.get_time_zone_from_system()["bias"])
	var unix: int = int(Time.get_unix_time_from_system()) + bias * 60 - 86400
	return Time.get_date_string_from_unix_time(unix)

func _streak() -> int:
	var last: String = String(s["done_day"])
	return int(s["streak"]) if last == today() or last == _yesterday() else 0

func _count(key: String) -> int:
	var c: Dictionary = s["count"]
	return int(c.get(key, 0))

func track(key: String) -> void:
	_new_day()
	var c: Dictionary = s["count"]
	c[key] = _count(key) + 1
	if key == "shift":
		s["shifts"] = int(s["shifts"]) + 1
		var hud: Node = plugin("MzHUD")
		if hud != null:
			hud.call("add_mood", 4.0)
	var all_done: bool = true
	for k: String in GOALS:
		if _count(k) < int(GOALS[k][1]):
			all_done = false
	if all_done and String(s["done_day"]) != today():
		s["streak"] = _streak() + 1
		s["best"] = maxi(int(s["best"]), int(s["streak"]))
		s["done_day"] = today()
		var bank: Node = plugin("MzBank")
		if bank != null:
			bank.call("earn", 100)
	save_state("goals", s)

func check_balance(balance: int) -> void:
	if balance >= 500 and not bool(s["saved"]):
		s["saved"] = true
		save_state("goals", s)

func show_goals() -> void:
	_new_day()
	var box: VBoxContainer = open_modal("Daily Goals")
	make_label(box, "Streak: %d din (teeno poore karo: +100)" % _streak())
	for k: String in GOALS:
		var need: int = int(GOALS[k][1])
		var have: int = mini(_count(k), need)
		make_label(box, "%s %s (%d/%d)" % ["[x]" if have >= need else "[  ]", GOALS[k][0], have, need])
	make_label(box, "Achievements", 30)
	var list: Array = [
		["Pehli kamai", int(s["shifts"]) >= 1],
		["Mehnati: 10 shifts", int(s["shifts"]) >= 10],
		["Bachat: bank mein 500", bool(s["saved"])],
		["3 din ki streak", int(s["best"]) >= 3],
		["7 din ki streak", int(s["best"]) >= 7],
	]
	for a: Array in list:
		var l: Label = make_label(box, ("Unlocked: " if a[1] else "Locked: ") + String(a[0]), 24)
		l.modulate = Color(1, 0.85, 0.3) if a[1] else Color(0.6, 0.6, 0.6)
