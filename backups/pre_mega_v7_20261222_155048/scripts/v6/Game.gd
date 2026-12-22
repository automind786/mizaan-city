extends Node2D
class_name MizaanV6Game

const DATA: Script = preload("res://scripts/v6/Data.gd")
const HUD: Script = preload("res://scripts/v6/Hud.gd")
const SFX: Script = preload("res://scripts/v6/Sfx.gd")

var data: Dictionary = {}
var hud: MizaanV6Hud
var sfx: MizaanV6Sfx
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var clock_accum: float = 0.0
var weather_accum: float = 0.0
var traffic_accum: float = 0.0
var traffic_state: int = 0
var work_left: float = 0.0
var work_duration: float = 8.0
var work_coins: int = 0
var work_xp: int = 0
var message: String = "Welcome to Mizaan City — learn, work, rest and grow."
var drops: Array[Vector2] = []
var clouds: Array[float] = [0.0, 130.0, 270.0]

func _ready() -> void:
	rng.randomize()
	data = DATA.load_data()
	sfx = SFX.new() as MizaanV6Sfx
	add_child(sfx)
	sfx.enabled = bool(data.get("sound", true))
	hud = HUD.new() as MizaanV6Hud
	add_child(hud)
	hud.setup(self)
	for i: int in range(36):
		drops.append(Vector2(rng.randf_range(0.0, 420.0), rng.randf_range(0.0, 850.0)))
	_refresh()

func _process(delta: float) -> void:
	clock_accum += delta
	if clock_accum >= 0.5:
		clock_accum = 0.0
		_tick_clock()
	weather_accum += delta
	traffic_accum += delta
	if weather_accum >= 48.0:
		weather_accum = 0.0
		var kinds: Array[String] = ["Sunny", "Breezy", "Light Rain"]
		data["weather"] = kinds[rng.randi_range(0, 2)]
	if traffic_accum >= 4.0:
		traffic_accum = 0.0
		traffic_state = (traffic_state + 1) % 3
	if str(data["weather"]) == "Light Rain":
		for i: int in range(drops.size()):
			var p: Vector2 = drops[i] + Vector2(delta * 95.0, delta * 260.0)
			if p.y > 860.0 or p.x > 440.0:
				p = Vector2(rng.randf_range(-30.0, 300.0), -10.0)
			drops[i] = p
	for i: int in range(clouds.size()):
		clouds[i] = fposmod(clouds[i] + delta * (5.0 + float(i)), 480.0)
	if work_left > 0.0:
		work_left = maxf(0.0, work_left - delta)
		if work_left == 0.0:
			_reward(work_xp, work_coins, "Work/study session complete! Salary and XP earned.")
	_refresh()
	queue_redraw()

func _tick_clock() -> void:
	var minute: int = int(data["minute"]) + 1
	if minute >= 1440:
		minute = 0
		data["day"] = int(data["day"]) + 1
		var balance: int = int(data["bank"])
		var previous_interest_day: int = int(data["interest_day"])
		if int(data["day"]) > previous_interest_day:
			data["bank"] = balance + int(floor(float(balance) * 0.05))
			data["interest_day"] = int(data["day"])
			message = "New day! Bank credited 5% interest."
		data["energy"] = minf(float(data["max_stamina"]), float(data["energy"]) + 25.0)
		data["mood"] = minf(100.0, float(data["mood"]) + 10.0)
	data["minute"] = minute
	data["hunger"] = maxf(0.0, float(data["hunger"]) - 0.025)
	data["energy"] = maxf(0.0, float(data["energy"]) - 0.008)
	if minute % 20 == 0:
		_save()

func visit_place(place: String) -> void:
	sfx.click()
	match place:
		"PARK":
			data["mood"] = minf(100.0, float(data["mood"]) + 28.0)
			data["energy"] = minf(float(data["max_stamina"]), float(data["energy"]) + 22.0)
			_reward(8, 10, "A peaceful park break restored Mood and Energy.")
		"CAFE", "MARKET":
			var price: int = 30 if place == "CAFE" else 25
			if int(data["coins"]) >= price:
				data["coins"] = int(data["coins"]) - price
				data["hunger"] = 100.0
				data["energy"] = minf(float(data["max_stamina"]), float(data["energy"]) + 35.0)
				message = "Meal enjoyed. Hunger restored and Energy boosted."
			else:
				message = "Not enough coins for food. Complete a work shift."
		"GYM":
			if float(data["energy"]) >= 15.0:
				data["energy"] = maxf(0.0, float(data["energy"]) - 15.0)
				data["max_stamina"] = minf(200.0, float(data["max_stamina"]) + 5.0)
				data["energy"] = minf(float(data["max_stamina"]), float(data["energy"]) + 20.0)
				_reward(12, 15, "Workout done! Maximum stamina increased.")
			else:
				message = "Rest first. Gym needs 15 Energy."
		"WORKSHOP", "TECH_HUB", "LIBRARY":
			_start_shift(place)
		"BANK":
			open_menu("bank")
		_:
			message = "Enjoy exploring this city."
	_save()
	_refresh()

func _start_shift(place: String) -> void:
	if work_left > 0.0:
		message = "A shift is already in progress."
	elif float(data["energy"]) < 10.0:
		message = "Energy is low. Visit Park or Cafe first."
	else:
		work_left = work_duration
		work_coins = 45 if place == "TECH_HUB" else (30 if place == "WORKSHOP" else 22)
		work_xp = 35 if place == "LIBRARY" else 30
		data["energy"] = maxf(0.0, float(data["energy"]) - 10.0)
		message = "%s session started — progress bar is running." % place.replace("_", " ")

func _reward(xp_amount: int, coin_amount: int, text: String) -> void:
	data["xp"] = int(data["xp"]) + xp_amount
	data["coins"] = int(data["coins"]) + coin_amount
	data["level"] = 1 + int(int(data["xp"]) / 100)
	message = text
	_save()

func deposit(amount: int) -> void:
	if amount > 0 and amount <= int(data["coins"]):
		data["coins"] = int(data["coins"]) - amount
		data["bank"] = int(data["bank"]) + amount
		message = "Deposited %d coins." % amount
	else:
		message = "Invalid deposit amount."
	_save()
	_refresh()

func withdraw(amount: int) -> void:
	if amount > 0 and amount <= int(data["bank"]):
		data["bank"] = int(data["bank"]) - amount
		data["coins"] = int(data["coins"]) + amount
		message = "Withdrawn %d coins." % amount
	else:
		message = "Invalid withdrawal amount."
	_save()
	_refresh()

func open_menu(which: String) -> void:
	sfx.click()
	match which:
		"stats":
			hud.show_panel("Stats", "Level %d  •  XP %d\nMax stamina %.0f\nEnergy %.0f  Hunger %.0f  Mood %.0f\nDay %d  •  Weather %s" % [int(data["level"]), int(data["xp"]), float(data["max_stamina"]), float(data["energy"]), float(data["hunger"]), float(data["mood"]), int(data["day"]), str(data["weather"])])
		"shop":
			hud.show_panel("Shop", "Healthy meal — 30 coins\nFruit basket — 25 coins\nPlant — 20 coins\nFood is available at CAFE and MARKET.")
		"bank":
			hud.show_panel("Bank", "Balance: %d coins\nDaily interest: 5%% on each new in-game day.\nEnter amount below to Deposit or Withdraw." % int(data["bank"]))
		"sound":
			data["sound"] = not bool(data["sound"])
			sfx.enabled = bool(data["sound"])
			message = "Sound " + ("ON" if sfx.enabled else "OFF")
			_save()
		"reset":
			hud.show_panel("Reset", "Reset is intentionally disabled to protect your existing v5 save data.")
	_refresh()

func _save() -> void:
	DATA.save_data(data)

func _refresh() -> void:
	if hud != null:
		var pct: float = (1.0 - work_left / work_duration) * 100.0 if work_left > 0.0 else 0.0
		hud.refresh(data, pct, message)

func _draw() -> void:
	var size: Vector2 = get_viewport_rect().size
	var w: float = size.x
	var h: float = size.y
	var minute: float = float(data.get("minute", 510))
	var sun: float = clampf(sin(minute / 1440.0 * TAU - PI * 0.5) * 0.5 + 0.5, 0.12, 1.0)
	var sky: Color = Color(0.30, 0.60, 0.85).lerp(Color(0.035, 0.055, 0.13), 1.0 - sun)
	if str(data["weather"]) == "Light Rain":
		sky = sky.lerp(Color(0.38, 0.43, 0.49), 0.38)
	draw_rect(Rect2(Vector2.ZERO, size), sky)
	for i: int in range(clouds.size()):
		var p: Vector2 = Vector2(clouds[i] - 40.0, 95.0 + float(i) * 42.0)
		draw_circle(p, 14.0, Color(0.92, 0.95, 0.98, 0.82))
		draw_circle(p + Vector2(17, -4), 19.0, Color(0.92, 0.95, 0.98, 0.82))
		draw_circle(p + Vector2(38, 1), 13.0, Color(0.92, 0.95, 0.98, 0.82))
	var horizon: float = h * 0.40
	draw_rect(Rect2(0, horizon, w, h - horizon), Color(0.30, 0.44, 0.33))
	_building(Rect2(10, horizon - 115, w * 0.26, 150), Color(0.68, 0.43, 0.29), "WORKSHOP")
	_building(Rect2(w * 0.35, horizon - 145, w * 0.29, 180), Color(0.52, 0.59, 0.66), "TECH HUB")
	_building(Rect2(w * 0.70, horizon - 105, w * 0.27, 140), Color(0.75, 0.62, 0.42), "CAFE")
	var road_y: float = h * 0.59
	draw_rect(Rect2(0, road_y, w, h * 0.18), Color(0.15, 0.17, 0.20))
	draw_rect(Rect2(0, road_y - 5, w, 5), Color(0.76, 0.73, 0.63))
	draw_rect(Rect2(0, road_y + h * 0.18, w, 6), Color(0.76, 0.73, 0.63))
	for i: int in range(6):
		draw_rect(Rect2(float(i) * w / 5.0, road_y + h * 0.09, w * 0.065, 3), Color(0.94, 0.88, 0.63))
	_draw_light(Vector2(w * 0.80, road_y - 42))
	_car(Vector2(w * 0.16, road_y + 20), traffic_state == 2)
	_car(Vector2(w * 0.56, road_y + 80), traffic_state == 0)
	var park_y: float = h * 0.80
	draw_rect(Rect2(0, park_y, w, h * 0.20), Color(0.22, 0.46, 0.28))
	for i: int in range(4):
		var x: float = 25.0 + float(i) * w / 4.0
		draw_rect(Rect2(x, park_y - 32, 5, 32), Color(0.32, 0.20, 0.12))
		draw_circle(Vector2(x + 2, park_y - 40), 18, Color(0.10, 0.36, 0.18))
	draw_rect(Rect2(w * 0.54, park_y + 25, 52, 6), Color(0.43, 0.25, 0.12))
	draw_rect(Rect2(w * 0.64, park_y + 14, 12, 25), Color(0.18, 0.22, 0.24))
	draw_circle(Vector2(w * 0.30, park_y + 42), 11, Color(0.05, 0.07, 0.08), false, 2)
	draw_circle(Vector2(w * 0.38, park_y + 42), 11, Color(0.05, 0.07, 0.08), false, 2)
	if str(data["weather"]) == "Light Rain":
		for p: Vector2 in drops:
			draw_line(p, p + Vector2(8, 14), Color(0.75, 0.86, 1.0, 0.7), 1.4)
		for i: int in range(5):
			var rx: float = float(i) * w / 5.0 + fposmod(float(Time.get_ticks_msec()) * 0.02, 20.0)
			draw_arc(Vector2(rx, road_y + 45 + float(i % 2) * 55), 8, 0, TAU, 16, Color(0.75, 0.85, 0.92, 0.55), 1.0)
	if sun < 0.30:
		draw_rect(Rect2(0, horizon - 150, w, 180), Color(0.04, 0.05, 0.12, 0.18))

func _building(rect: Rect2, tint: Color, sign_text: String) -> void:
	draw_rect(rect, tint)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 8)), tint.darkened(0.35))
	var cols: int = maxi(2, int(rect.size.x / 34.0))
	for x_index: int in range(cols):
		for y_index: int in range(3):
			var x: float = rect.position.x + 8 + float(x_index) * (rect.size.x - 20) / float(cols)
			var y: float = rect.position.y + 20 + float(y_index) * 30
			draw_rect(Rect2(x, y, 14, 18), Color(0.18, 0.31, 0.42))
			draw_line(Vector2(x + 2, y + 4), Vector2(x + 12, y + 4), Color(0.65, 0.80, 0.86, 0.7), 1)
	draw_rect(Rect2(rect.position.x + 5, rect.end.y - 31, rect.size.x - 10, 23), Color(0.10, 0.13, 0.17))
	draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 8, rect.end.y - 15), sign_text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16, 10, Color(0.80, 0.96, 1.0))
	draw_rect(Rect2(rect.position.x + 10, rect.position.y - 8, 20, 8), Color(0.72, 0.76, 0.78))
	draw_rect(Rect2(rect.end.x - 32, rect.position.y - 7, 24, 6), Color(0.10, 0.21, 0.35))

func _draw_light(p: Vector2) -> void:
	draw_rect(Rect2(p, Vector2(8, 44)), Color(0.08, 0.09, 0.10))
	draw_rect(Rect2(p + Vector2(-5, -23), Vector2(18, 48)), Color(0.04, 0.05, 0.06))
	var red: Color = Color(0.95, 0.10, 0.08) if traffic_state == 0 else Color(0.25, 0.08, 0.08)
	var yellow: Color = Color(0.98, 0.70, 0.08) if traffic_state == 1 else Color(0.25, 0.18, 0.05)
	var green: Color = Color(0.10, 0.90, 0.28) if traffic_state == 2 else Color(0.05, 0.20, 0.08)
	draw_circle(p + Vector2(4, -15), 5, red)
	draw_circle(p + Vector2(4, 0), 5, yellow)
	draw_circle(p + Vector2(4, 15), 5, green)

func _car(p: Vector2, moving: bool) -> void:
	var dx: float = fposmod(float(Time.get_ticks_msec()) * 0.025, 24.0) if moving else 0.0
	var q: Vector2 = p + Vector2(dx, 0)
	draw_rect(Rect2(q, Vector2(46, 19)), Color(0.83, 0.32, 0.16))
	draw_rect(Rect2(q + Vector2(9, -7), Vector2(26, 9)), Color(0.40, 0.66, 0.76))
	draw_circle(q + Vector2(10, 19), 5, Color(0.04, 0.05, 0.06))
	draw_circle(q + Vector2(37, 19), 5, Color(0.04, 0.05, 0.06))
