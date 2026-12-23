extends "res://scripts/plugins/PluginBase.gd"

const SKILLS: Array[String] = ["Coding", "Business", "Health", "Knowledge"]
const COOLDOWN: float = 20.0
var s: Dictionary = {"xp": {}}
var ready_at: Dictionary = {}
var buttons: Dictionary = {}

func _ready() -> void:
	setup_ui(93)
	s = load_state("career", s)
	var b: Button = make_button(root, "Career", show_board)
	b.position = Vector2(root.size.x - 122, root.size.y * 0.38 + 320)
	var timer: Timer = Timer.new()
	timer.autostart = true
	timer.wait_time = 0.5
	timer.timeout.connect(_tick)
	add_child(timer)

func _xp(skill: String) -> int:
	var all: Dictionary = s["xp"]
	return int(all.get(skill, 0))

func _left(skill: String) -> int:
	return maxi(0, ceili(float(ready_at.get(skill, 0.0)) - Time.get_unix_time_from_system()))

func _tick() -> void:
	if not is_instance_valid(modal):
		return
	for skill: String in buttons:
		var b: Button = buttons[skill]
		var left: int = _left(skill)
		b.disabled = left > 0
		b.text = "Wait %ds" % left if left > 0 else "Practice (+20 XP +10 Coins)"

func _practice(skill: String) -> void:
	if _left(skill) > 0:
		return
	ready_at[skill] = Time.get_unix_time_from_system() + COOLDOWN
	var all: Dictionary = s["xp"]
	all[skill] = _xp(skill) + 20
	save_state("career", s)
	var bank: Node = plugin("MzBank")
	if bank != null:
		bank.call("earn", 10)
	var hud: Node = plugin("MzHUD")
	if hud != null:
		hud.call("add_mood", 3.0)
	show_board()

func show_board() -> void:
	var box: VBoxContainer = open_modal("Career & Skills Board")
	buttons.clear()
	for skill: String in SKILLS:
		make_label(box, "%s  -  Level %d" % [skill, floori(_xp(skill) / 100.0) + 1])
		var bar: ProgressBar = ProgressBar.new()
		bar.value = _xp(skill) % 100
		bar.custom_minimum_size = Vector2(0, 26)
		box.add_child(bar)
		buttons[skill] = make_button(box, "", _practice.bind(skill))
	_tick()
