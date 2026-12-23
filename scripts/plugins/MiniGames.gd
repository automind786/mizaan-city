extends "res://scripts/plugins/PluginBase.gd"

const DAILY_CAP: int = 20
var s: Dictionary = {"day": "", "wins": 0}
var answer: int = 0

func _ready() -> void:
	setup_ui(97)
	s = load_state("arcade", s)
	var b: Button = make_button(root, "Arcade", show_game)
	b.custom_minimum_size = Vector2(100, 48)
	b.position = Vector2(12, 538)

func _new_day() -> void:
	if String(s["day"]) != today():
		s["day"] = today()
		s["wins"] = 0

func show_game() -> void:
	_new_day()
	var x: int = randi_range(2, 12)
	var y: int = randi_range(2, 12)
	var times: bool = randf() < 0.5
	answer = x * y if times else x + y
	var options: Array[int] = [answer]
	while options.size() < 3:
		var wrong: int = answer + randi_range(-6, 6)
		if wrong > 0 and not options.has(wrong):
			options.append(wrong)
	options.shuffle()
	var box: VBoxContainer = open_modal("Quick Math Sprint")
	make_label(box, "Aaj ke inaam: %d/%d" % [int(s["wins"]), DAILY_CAP])
	make_label(box, "%d %s %d = ?" % [x, "×" if times else "+", y], 56)
	for n: int in options:
		make_button(box, str(n), _pick.bind(n))

func _pick(n: int) -> void:
	_new_day()
	var msg: String = "Galat! Sahi jawab %d tha" % answer
	if n == answer:
		msg = "Sahi jawab! (aaj ke inaam poore)"
		if int(s["wins"]) < DAILY_CAP:
			s["wins"] = int(s["wins"]) + 1
			save_state("arcade", s)
			var bank: Node = plugin("MzBank")
			if bank != null:
				bank.call("earn", 15)
			var hud: Node = plugin("MzHUD")
			if hud != null:
				hud.call("add_mood", 4.0)
			msg = "Sahi jawab! +15 Coins, +4 Mood"
	var toast: Node = plugin("MzToast")
	if toast != null:
		toast.call("show_toast", msg)
	show_game()
