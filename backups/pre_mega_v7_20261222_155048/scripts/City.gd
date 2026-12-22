extends Node2D

const SaveManager := preload("res://scripts/SaveManager.gd")
const Missions := preload("res://scripts/Missions.gd")
const Sfx := preload("res://scripts/Sfx.gd")
const DayNight := preload("res://scripts/DayNight.gd")
const CityLife := preload("res://scripts/CityLife.gd")
const HUD := preload("res://scripts/HUD.gd")
const MAP_SIZE := Vector2(1440, 2560)
const RANKS: Array[String] = ["Beginner", "Learner", "Builder", "Expert", "Master"]
const PLACES: Dictionary = {
	"PARK": {"rect": Rect2(120, 520, 480, 420), "color": Color("3f9b4f"), "solid": false},
	"WORKSHOP": {"rect": Rect2(880, 640, 400, 300), "color": Color("c9772f"), "solid": true},
	"BANK": {"rect": Rect2(160, 1640, 400, 300), "color": Color("3b6fb6"), "solid": true},
	"MARKET": {"rect": Rect2(880, 1640, 400, 300), "color": Color("a3489a"), "solid": true},
	"LIBRARY": {"rect": Rect2(160, 2120, 400, 280), "color": Color("7a5c48"), "solid": true},
	"CAFE": {"rect": Rect2(880, 2120, 400, 280), "color": Color("b5544d"), "solid": true},
}

var _data: Dictionary = {}
var _buttons: Dictionary = {}
var _inside: Dictionary = {}
var _level := 1
var _spawn := Vector2.ZERO
var _sfx: Sfx
var _night: DayNight
var _hud: HUD

@onready var player: CharacterBody2D = $Player

func _ready() -> void:
	var window: Window = get_window()
	window.content_scale_size = Vector2i(720, 1280)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_spawn = player.position
	_data = SaveManager.load_game()
	var done: int = _data["total_missions_done"]
	_data["total_missions_done"] = maxi(done, int(_data["mission"]))
	SaveManager.update_streak(_data)
	_level = _level_for(_data["xp"])

	_sfx = Sfx.new()
	add_child(_sfx)
	_sfx.muted = _data["muted"] == 1
	_night = DayNight.new()
	add_child(_night)
	_build_world()
	add_child(CityLife.new())
	_hud = HUD.new()
	add_child(_hud)
	_hud.clicked.connect(func() -> void: _sfx.beep("click"))
	_hud.stats_pressed.connect(func() -> void: _hud.open_stats(_data))
	_hud.mute_pressed.connect(_toggle_mute)
	_hud.reset_confirmed.connect(_reset)
	player.setup_camera(MAP_SIZE)
	_refresh()
	_hud.toast("Welcome! Day streak: %d" % _data["day_streak"])

func _quad(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)])

func _rect(rect: Rect2, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.polygon = _quad(rect)
	poly.color = color
	add_child(poly)

func _circle(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 20:
		points.append(center + Vector2.from_angle(TAU * i / 20.0) * radius)
	return points

func _build_world() -> void:
	_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("7fb069"))
	_rect(Rect2(660, 0, 120, MAP_SIZE.y), Color("6b6f76"))
	_rect(Rect2(0, 1220, MAP_SIZE.x, 120), Color("6b6f76"))
	for y: int in range(40, 2560, 120):
		_rect(Rect2(717, y, 6, 50), Color("e8e8e8"))
	for spot: Vector2 in [Vector2(80, 200), Vector2(300, 320), Vector2(1100, 240), Vector2(1340, 440),
			Vector2(80, 1500), Vector2(1360, 1500), Vector2(1100, 1100), Vector2(300, 1080)]:
		var tree := Polygon2D.new()
		tree.polygon = _circle(spot, 46.0)
		tree.color = Color("2f6b3a")
		add_child(tree)
	for y: int in range(200, 2560, 440):
		for x: float in [640.0, 800.0]:
			_rect(Rect2(x - 4, y, 8, 40), Color("333844"))
			_night.add_glow(_circle(Vector2(x, y), 70.0), Color(1.0, 0.8, 0.35, 0.3))
			_night.add_glow(_circle(Vector2(x, y), 12.0), Color(1.0, 0.95, 0.7))

	for key: String in PLACES:
		var rect: Rect2 = PLACES[key]["rect"]
		var color: Color = PLACES[key]["color"]
		_rect(rect.grow(10), color.darkened(0.35))
		_rect(rect, color)
		var solid: bool = PLACES[key]["solid"]
		if solid:
			for i: int in 4:
				var pane := Rect2(rect.position + Vector2(40 + i * 92, rect.size.y - 70), Vector2(44, 40))
				_rect(pane, Color("24303f"))
				_night.add_glow(_quad(pane), Color(1.0, 0.82, 0.4))
			var body := StaticBody2D.new()
			body.position = rect.get_center()
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = rect.size
			shape.shape = box
			body.add_child(shape)
			add_child(body)

		var title: Label = _world_label(key, 46)
		title.position = rect.position + Vector2(0, rect.size.y / 2.0 - 50)
		title.size.x = rect.size.x

		var button := Button.new()
		button.text = "INTERACT"
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 30)
		button.size = Vector2(220, 80)
		button.position = Vector2(rect.get_center().x - 110, rect.position.y - 95)
		button.z_index = 10
		button.visible = false
		button.pressed.connect(_interact.bind(key))
		add_child(button)
		_buttons[key] = button

func _world_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label

func _popup(text: String) -> void:
	var label: Label = _world_label(text, 30)
	label.z_index = 30
	label.position = player.position + Vector2(-150, -90)
	label.size.x = 300
	var tween: Tween = label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 90, 1.2)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.2)
	tween.tween_callback(label.queue_free)

func _level_for(xp: int) -> int:
	return floori(xp / 100.0) + 1

func _rank(level: int) -> String:
	return RANKS[mini(level, RANKS.size()) - 1]

func _current() -> Dictionary:
	var index: int = _data["mission"]
	return Missions.LIST[index] if index < Missions.LIST.size() else {}

func _change(key: String, amount: int) -> void:
	var value: int = _data[key]
	_data[key] = maxi(0, value + amount)

# XP do; Cafe mood ho to +5 bonus
func _gain_xp(amount: int) -> int:
	if _data["mood"] > 0:
		_change("mood", -1)
		amount += 5
	_change("xp", amount)
	return amount

func _refresh() -> void:
	_data["energy"] = mini(100, int(_data["energy"]))
	_data["best_coins"] = maxi(int(_data["best_coins"]), int(_data["coins"]))
	var m: Dictionary = _current()
	var text: String = "Sab missions complete!" if m.is_empty() else "Mission: %s" % m["title"]
	var level: int = _level_for(_data["xp"])
	_hud.refresh(_data, level, _rank(level), text)
	SaveManager.save_game(_data)

func _announce(text: String, sound: String) -> void:
	var level: int = _level_for(_data["xp"])
	if level > _level:
		text += "\nLevel Up! Ab aap Lv. %d ho! (%s)" % [level, _rank(level)]
		sound = "level"
	_level = level
	_hud.toast(text)
	if not sound.is_empty():
		_sfx.beep(sound)
	_refresh()

func _complete_mission() -> void:
	var m: Dictionary = _current()
	var coins: int = m.get("reward_coins", 0)
	_change("energy", -int(m.get("energy_cost", 0)))
	_change("coins", coins)
	var xp: int = _gain_xp(int(m.get("reward_xp", 0)))
	_change("mission", 1)
	_change("total_missions_done", 1)
	_popup("+%d XP  +%d Coins" % [xp, coins])
	_announce("%s: complete!" % m["title"], "mission")

func _physics_process(_delta: float) -> void:
	var m: Dictionary = _current()
	var target := Rect2()
	for key: String in PLACES:
		var rect: Rect2 = PLACES[key]["rect"]
		var solid: bool = PLACES[key]["solid"]
		var button: Button = _buttons[key]
		button.visible = rect.grow(80).has_point(player.position)
		var zone: Rect2 = rect.grow(80) if solid else rect
		var inside: bool = zone.has_point(player.position)
		var entered: bool = inside and not _inside.get(key, false)
		_inside[key] = inside
		if m.get("target_place", "") == key:
			target = rect
			if entered and int(m.get("energy_cost", 0)) == 0:
				_complete_mission()
				m = {}
	player.set_target(target)
	_hud.set_map(PLACES, player.position, target)

func _interact(key: String) -> void:
	_sfx.beep("click")
	var m: Dictionary = _current()
	if m.get("target_place", "") == key:
		if int(_data["energy"]) >= int(m.get("energy_cost", 0)):
			_complete_mission()
			return
		if key != "PARK":
			_announce("Energy kam hai. Park mein aaram karo.", "")
			return
	var energy: int = _data["energy"]
	var coins: int = _data["coins"]
	match key:
		"PARK":
			_change("energy", 10)
			_announce("Aaram kiya. Energy +10", "")
		"WORKSHOP", "LIBRARY":
			if energy < 10:
				_announce("Energy kam hai. Park mein aaram karo.", "")
				return
			_change("energy", -10)
			var xp: int = _gain_xp(15 if key == "LIBRARY" else 5)
			_popup("+%d XP" % xp)
			_announce("Nayi skill padhi!" if key == "LIBRARY" else "Practice ki!", "")
		"BANK":
			_announce("Bank balance: %d Coins" % coins, "")
		"MARKET", "CAFE":
			var price: int = 30 if key == "CAFE" else 20
			if coins < price:
				_announce("%d Coins chahiye." % price, "")
				return
			if key == "MARKET" and energy >= 100:
				_announce("Energy already full hai.", "")
				return
			_change("coins", -price)
			_change("energy", 30 if key == "CAFE" else 25)
			if key == "CAFE":
				_data["mood"] = 3
			_popup("-%d Coins" % price)
			_announce("Mood boost! Agle 3 XP rewards par +5" if key == "CAFE" else "Snack khaya!", "coin")

func _toggle_mute() -> void:
	_data["muted"] = 0 if _data["muted"] == 1 else 1
	_sfx.muted = _data["muted"] == 1
	if _sfx.muted:
		_sfx.stop_all()
	_refresh()

# Progress reset; lifetime stats, streak aur sound setting rehte hain
func _reset() -> void:
	for key: String in ["energy", "coins", "xp", "mission", "mood"]:
		_data[key] = SaveManager.DEFAULTS[key]
	_level = 1
	_inside.clear()
	player.position = _spawn
	player.camera.reset_smoothing()
	_hud.toast("Progress reset ho gaya.")
	_refresh()
