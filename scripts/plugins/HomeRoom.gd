extends "res://scripts/plugins/PluginBase.gd"

const HABITS: Dictionary = {"walk": "Fajr / Morning Walk", "water": "Paani 8 Glass", "study": "Padhai 20 min"}
const NAP_COOLDOWN: int = 300
var s: Dictionary = {"day": "", "done": [], "level": 1, "nap": 0.0}

func _ready() -> void:
	setup_ui(96)
	s = load_state("home", s)
	var b: Button = make_button(root, "Home", show_home)
	b.custom_minimum_size = Vector2(100, 48)
	b.position = Vector2(12, 484)

func _toast(msg: String) -> void:
	var toast: Node = plugin("MzToast")
	if toast != null:
		toast.call("show_toast", msg)

func _mood(v: float) -> void:
	var hud: Node = plugin("MzHUD")
	if hud != null:
		hud.call("add_mood", v)

func _since_nap() -> int:
	return int(Time.get_unix_time_from_system() - float(s["nap"]))

func _nap() -> void:
	if _since_nap() < NAP_COOLDOWN:
		_toast("Abhi aaram ho chuka, %ds baad" % (NAP_COOLDOWN - _since_nap()))
		return
	s["nap"] = Time.get_unix_time_from_system()
	save_state("home", s)
	_mood(15.0 + 5.0 * int(s["level"]))
	_toast("Power nap poora, taazgi aa gayi!")
	show_home()

func _habit(key: String) -> void:
	var done: Array = s["done"]
	if done.has(key):
		return
	done.append(key)
	save_state("home", s)
	var market: Node = plugin("MzMarket")
	var shoes: bool = market != null and bool(market.call("owns", "shoes"))
	_mood(7.0 if key == "walk" and shoes else 3.0)
	_toast("MashaAllah! " + String(HABITS[key]) + " done")
	show_home()

func _upgrade() -> void:
	var bank: Node = plugin("MzBank")
	var level: int = int(s["level"])
	if bank == null or level >= 5 or not bool(bank.call("spend", level * 100)):
		_toast("Coins kam hain")
		return
	s["level"] = level + 1
	save_state("home", s)
	show_home()

func show_home() -> void:
	if String(s["day"]) != today():
		s["day"] = today()
		s["done"] = []
	var box: VBoxContainer = open_modal("My Home & Habits")
	var level: int = int(s["level"])
	var energy: int = clampi(100 - floori(_since_nap() / 120.0), 20, 100)
	make_label(box, "Energy: %d%%   |   Room Level %d" % [energy, level])
	make_button(box, "Power Nap", _nap)
	var done: Array = s["done"]
	for key: String in HABITS:
		var b: Button = make_button(box, ("[x] " if done.has(key) else "[  ] ") + String(HABITS[key]), _habit.bind(key))
		b.disabled = done.has(key)
	if level < 5:
		make_button(box, "Room upgrade (%d coins)" % (level * 100), _upgrade)
