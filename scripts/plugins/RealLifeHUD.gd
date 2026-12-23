extends "res://scripts/plugins/PluginBase.gd"

const TOP_Y: float = 235.0
const WEATHERS: Array[String] = ["Sunny", "Breezy", "Light Rain"]
const DAYS: Array[String] = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
var s: Dictionary = {"hunger": 90.0, "mood": 80.0}
var fx: Control
var info: Label
var hunger_bar: ProgressBar
var mood_bar: ProgressBar
var weather: int = 0
var weather_left: float = 60.0
var second: float = 0.0
var ticks: int = 0
var t: float = 0.0

func _ready() -> void:
	preload("res://scripts/plugins/HudDeclutter.gd").apply(self)
	setup_ui(80)
	s = load_state("life", s)
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.draw.connect(_draw_fx)
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(12, TOP_Y)
	panel.custom_minimum_size = Vector2(250, 0)
	root.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	info = make_label(box, "", 18)
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	hunger_bar = _bar(box, "Pet bhara")
	mood_bar = _bar(box, "Mood")
	make_button(box, "Khana (30)", _eat).custom_minimum_size = Vector2(0, 48)
	_refresh()

func _bar(parent: Node, title: String) -> ProgressBar:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var l: Label = make_label(row, title, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2(80, 0)
	var p: ProgressBar = ProgressBar.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(p)
	return p

func _eat() -> void:
	var bank: Node = plugin("MzBank")
	if bank == null or float(s["hunger"]) > 95.0 or not bool(bank.call("spend", 30)):
		return
	s["hunger"] = minf(100.0, float(s["hunger"]) + 35.0)
	add_mood(5.0)
	var goals: Node = plugin("MzGoals")
	if goals != null:
		goals.call("track", "eat")

func add_mood(v: float) -> void:
	s["mood"] = clampf(float(s["mood"]) + v, 0.0, 100.0)
	save_state("life", s)
	_refresh()

func _refresh() -> void:
	var d: Dictionary = Time.get_datetime_dict_from_system()
	info.text = "%s %02d:%02d  |  %s" % [DAYS[int(d["weekday"])], d["hour"], d["minute"], WEATHERS[weather]]
	hunger_bar.value = float(s["hunger"])
	mood_bar.value = float(s["mood"])

func _process(delta: float) -> void:
	t += delta
	second += delta
	weather_left -= delta
	if weather_left <= 0.0:
		weather = randi() % WEATHERS.size()
		weather_left = randf_range(60.0, 120.0)
	if second >= 1.0:
		second = 0.0
		ticks += 1
		s["hunger"] = maxf(0.0, float(s["hunger"]) - 0.12)
		var drop: float = 0.3 if float(s["hunger"]) < 30.0 else 0.03
		s["mood"] = maxf(0.0, float(s["mood"]) - drop)
		if ticks % 10 == 0:
			save_state("life", s)
		_refresh()
	fx.queue_redraw()

func _draw_fx() -> void:
	var sz: Vector2 = fx.size
	var hour: int = int(Time.get_time_dict_from_system()["hour"])
	if hour >= 19 or hour < 6:
		fx.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.05, 0.2, 0.25))
	if weather == 0:
		fx.draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.8, 0.3, 0.05))
	elif weather == 1:
		for i: int in 14:
			var p: Vector2 = Vector2(fposmod(i * 137.0 + t * 260.0, sz.x + 80.0) - 80.0, fposmod(i * 211.0, sz.y))
			fx.draw_line(p, p + Vector2(50, 4), Color(1, 1, 1, 0.25), 2.0)
	else:
		fx.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.2, 0.3, 0.45, 0.08))
		for i: int in 90:
			var p: Vector2 = Vector2(fposmod(i * 97.0 - t * 90.0, sz.x), fposmod(i * 173.0 + t * 700.0, sz.y))
			fx.draw_line(p, p + Vector2(-3, 20), Color(0.75, 0.85, 1.0, 0.55), 2.0)
