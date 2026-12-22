extends Node2D
const D = preload("res://scripts/v8/Data.gd")
const Sfx = preload("res://scripts/v8/Sfx.gd")
const Hud = preload("res://scripts/v8/Hud.gd")
const MAP: Vector2 = Vector2(2600, 3600)
const ROAD_X: Array[float] = [866.0, 1733.0]
const ROAD_Y: Array[float] = [900.0, 1800.0, 2700.0]
var s: Dictionary = {}
var player: Vector2 = Vector2(1300, 1700)
var face: float = 1.0
var walk: float = 0.0
var t: float = 0.0
var night: float = 0.0
var game_minute: int = 510
var game_day: int = 1
var clock_acc: float = 0.0
var weather: String = "Sunny"
var weather_acc: float = 0.0
var traffic_acc: float = 0.0
var traffic_state: int = 0
var rain_drops: Array[Vector2] = []
var joy_on: bool = false
var joy_from: Vector2 = Vector2.ZERO
var joy_to: Vector2 = Vector2.ZERO
var fx: Array[Dictionary] = []
var cam: Camera2D
var sfx: Sfx
var hud: Hud
var lights: Node2D

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("6aa84f"))
	s = D.load_save()
	var today: String = Time.get_date_string_from_system()
	var last: String = str(s["last_day"])
	if last != today:
		var y: String = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(today) - 86400)
		if last == y:
			s["day_streak"] = int(s["day_streak"]) + 1
		elif last.contains("-") or int(s["day_streak"]) == 0:
			s["day_streak"] = 1
		s["last_day"] = today
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(MAP.x)
	cam.limit_bottom = int(MAP.y)
	add_child(cam)
	lights = Node2D.new()
	lights.draw.connect(_draw_lights)
	add_child(lights)
	sfx = Sfx.new()
	sfx.muted = bool(s["muted"])
	add_child(sfx)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	for i: int in range(36):
		rain_drops.append(Vector2(randf_range(0.0, MAP.x), randf_range(0.0, MAP.y)))
	D.save(s)

func max_energy() -> int:
	return 100 + int(s["up_energy"]) * 20 + int(s["gym"]) * 2

func level() -> int:
	return 1 + int(s["xp"]) / 100

func target() -> int:
	return int(D.MISSIONS[posmod(int(s["mission"]), D.MISSIONS.size())][0])

func near() -> int:
	for i: int in range(D.POS.size()):
		if player.distance_to(D.POS[i] + Vector2(0, 70)) < 150.0:
			return i
	return -1

func pop(text: String, color: Color) -> void:
	fx.append({"p": player + Vector2(-60, -90 - fx.size() % 4 * 34), "v": Vector2(0, -45), "life": 1.6, "text": text, "c": color})

func burst() -> void:
	for i: int in range(36):
		fx.append({"p": player + Vector2(0, -30), "v": Vector2.from_angle(TAU * i / 36.0) * randf_range(80, 260), "life": 1.0, "text": "", "c": Color.from_hsv(randf(), 0.7, 1.0)})

func do_mission() -> void:
	var p: int = near()
	if p != target() or int(s["energy"]) < 15:
		return
	var old_level: int = level()
	var xp: int = int((60 if p == 7 else 30) * (1.0 + 0.2 * int(s["up_xp"])))
	s["energy"] = int(s["energy"]) - 15
	s["xp"] = int(s["xp"]) + xp
	s["coins"] = int(s["coins"]) + 20
	s["mood"] = mini(100, int(s["mood"]) + 5)
	s["mission"] = (int(s["mission"]) + 1) % D.MISSIONS.size()
	s["total_missions_done"] = int(s["total_missions_done"]) + 1
	s["best_coins"] = maxi(int(s["best_coins"]), int(s["coins"]))
	if p == 4:
		s["library_done"] = int(s["library_done"]) + 1
	if p == 6:
		s["gym_done"] = int(s["gym_done"]) + 1
		s["gym"] = mini(25, int(s["gym"]) + 1)
	pop("+%d XP" % xp, Color.AQUA)
	pop("+20 Coins", Color.GOLD)
	pop("-15 Energy", Color.SALMON)
	burst()
	if level() > old_level:
		pop("LEVEL UP!", Color.WHITE)
		burst()
	sfx.beep([523.0, 659.0, 784.0])
	D.save(s)

func rest() -> void:
	if near() != 0 and near() != 5:
		return
	s["energy"] = max_energy()
	pop("Energy full!", Color.GREEN)
	sfx.beep([392.0, 523.0])
	D.save(s)

func buy(key: String) -> void:
	var cost: int = 60 * (int(s[key]) + 1)
	if int(s[key]) >= 5 or int(s["coins"]) < cost:
		sfx.beep([180.0])
		return
	s["coins"] = int(s["coins"]) - cost
	s[key] = int(s[key]) + 1
	sfx.beep([659.0, 988.0])
	D.save(s)

func reset() -> void:
	s = D.defaults()
	player = Vector2(1300, 1700)
	sfx.muted = false
	D.save(s)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		joy_on = e.pressed
		joy_from = e.position
		joy_to = e.position
	elif e is InputEventMouseMotion and joy_on:
		joy_to = e.position

func _process(dt: float) -> void:
	t += dt
	clock_acc += dt
	if clock_acc >= 0.25:
		clock_acc = 0.0
		game_minute += 1
		if game_minute >= 1440:
			game_minute = 0
			game_day += 1
	weather_acc += dt
	if weather_acc >= 45.0:
		weather_acc = 0.0
		var wlist: Array[String] = ["Sunny", "Breezy", "Light Rain"]
		weather = wlist[randi() % 3]
	traffic_acc += dt
	if traffic_acc >= 5.0:
		traffic_acc = 0.0
		traffic_state = (traffic_state + 1) % 3
	if weather == "Light Rain":
		for i: int in range(rain_drops.size()):
			var rp: Vector2 = rain_drops[i] + Vector2(60.0, 220.0) * dt
			if rp.y > MAP.y or rp.x > MAP.x:
				rp = Vector2(randf_range(-40.0, MAP.x), -20.0)
			rain_drops[i] = rp
	night = clampf(sin(float(game_minute) / 1440.0 * TAU + PI * 0.5) * 0.5 + 0.5, 0.0, 0.85)
	if joy_on and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		joy_on = false
	var dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joy_on:
		dir = ((joy_to - joy_from) / 80.0).limit_length(1.0)
	if hud.modal.visible:
		dir = Vector2.ZERO
		joy_on = false
	if dir.length() > 0.1:
		player = (player + dir * (260.0 + 35.0 * int(s["up_speed"])) * dt).clamp(Vector2(30, 60), MAP - Vector2(30, 30))
		walk += dt * 11.0
		if absf(dir.x) > 0.1:
			face = signf(dir.x)
	cam.position = player
	_draw_extra_lights()
	for f: Dictionary in fx:
		f["p"] = Vector2(f["p"]) + Vector2(f["v"]) * dt
		f["life"] = float(f["life"]) - dt
	fx = fx.filter(func(f: Dictionary) -> bool: return float(f["life"]) > 0.0)
	queue_redraw()
	lights.queue_redraw()
	hud.refresh()

func oval(p: Vector2, r: float, c: Color) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, r, c)
	draw_set_transform(Vector2.ZERO)

func box(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func lamp_spots() -> Array[Vector2]:
	var a: Array[Vector2] = []
	for x: float in ROAD_X:
		for i: int in range(8):
			a.append(Vector2(x + 100, 200 + i * 410))
	return a

func _draw() -> void:
	box(0, 0, MAP.x, MAP.y, Color("6aa84f"))
	for i: int in range(70):
		var g: Vector2 = Vector2((i * 397) % 2160, (i * 631) % 3200)
		box(g.x, g.y, 26, 26, Color("78b85a"))
		draw_circle(g + Vector2(40, 10), 5, Color.from_hsv(fmod(i * 0.13, 1.0), 0.5, 1.0))
	for x: float in ROAD_X:
		box(x - 90, 0, 180, MAP.y, Color("b8b4aa"))
		box(x - 66, 0, 132, MAP.y, Color("44474f"))
		for i: int in range(40):
			box(x - 3, i * 80, 6, 40, Color("e8d56a"))
	for y: float in ROAD_Y:
		box(0, y - 90, MAP.x, 180, Color("b8b4aa"))
		box(0, y - 66, MAP.x, 132, Color("44474f"))
		for x: float in ROAD_X:
			for i: int in range(6):
				box(x - 62 + i * 22, y - 130, 12, 60, Color.WHITE)
	# depth sort: chhota y pehle
	var items: Array[Array] = [[player.y, "player", player, 0]]
	for i: int in range(D.POS.size()):
		items.append([D.POS[i].y, "place", D.POS[i], i])
	for i: int in range(24):
		var p: Vector2 = Vector2(90 + (i % 6) * 390, 200 + (i / 6) * 390)
		if absf(p.x - 720) > 130 and absf(p.x - 1440) > 130:
			items.append([p.y, "tree", p, i])
	for p: Vector2 in lamp_spots():
		items.append([p.y, "lamp", p, 0])
	for i: int in range(6):
		var y: float = ROAD_Y[i % 3] + (30 if i < 3 else -30)
		var x: float = fposmod(t * (150 + i * 17) * (1 if i < 3 else -1) + i * 500, MAP.x)
		items.append([y, "car", Vector2(x, y), i])
		var n: Vector2 = Vector2(ROAD_X[i % 2] - 80, fposmod(t * 45 + i * 530, MAP.y))
		items.append([n.y, "npc", n, i])
	items.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for it: Array in items:
		var kind: String = it[1]
		var p: Vector2 = it[2]
		var i: int = it[3]
		if kind == "place":
			draw_place(i, p)
		elif kind == "tree":
			oval(p, 46, Color(0, 0, 0, 0.25))
			box(p.x - 8, p.y - 50, 16, 50, Color("6d4c2f"))
			for k: int in range(3):
				draw_circle(p + Vector2(sin(t + i) * 3, -65 - k * 28), 44 - k * 9, Color("2f7d38").lightened(k * 0.14))
		elif kind == "lamp":
			oval(p, 14, Color(0, 0, 0, 0.3))
			box(p.x - 4, p.y - 100, 8, 100, Color("333a44"))
			draw_circle(p + Vector2(0, -104), 11, Color("fff3b0"))
		elif kind == "car":
			var d: float = 1.0 if i < 3 else -1.0
			oval(p, 58, Color(0, 0, 0, 0.3))
			box(p.x - 52, p.y - 36, 104, 28, D.COL[i + 1])
			box(p.x - 28, p.y - 58, 58, 24, D.COL[i + 1].darkened(0.2))
			box(p.x - 22, p.y - 54, 46, 16, Color("bfe8ff"))
			draw_circle(p + Vector2(-32, -8), 12, Color.BLACK)
			draw_circle(p + Vector2(32, -8), 12, Color.BLACK)
			draw_circle(p + Vector2(50 * d, -24), 5, Color.YELLOW)
			draw_circle(p + Vector2(-50 * d, -24), 5, Color.RED)
		else:
			var me: bool = kind == "player"
			var step: float = sin(walk if me else t * 8 + i) * 7
			var bob: Vector2 = Vector2(0, -absf(step) * 0.5)
			oval(p, 22, Color(0, 0, 0, 0.3))
			box(p.x - 11 + step, p.y - 18, 8, 18, Color("263248"))
			box(p.x + 3 - step, p.y - 18, 8, 18, Color("263248"))
			box(p.x - 15, p.y - 50 + bob.y, 30, 34, Color("ff7043") if me else D.COL[i])
			draw_circle(p + bob + Vector2(0, -62), 15, Color("e8b48a"))
			box(p.x - 15, p.y - 79 + bob.y, 30, 10, Color("2b1d16"))
			draw_circle(p + bob + Vector2(7 * (face if me else 1.0), -62), 3, Color.BLACK)

func draw_place(i: int, p: Vector2) -> void:
	var c: Color = D.COL[i]
	oval(p, 180, Color(0, 0, 0, 0.25))
	if i == 0:
		oval(p + Vector2(0, -20), 130, Color("9aa3ad"))
		oval(p + Vector2(0, -24), 112, Color("46b4e8"))
		for k: int in range(3):
			var r: float = fposmod(t * 40 + k * 35, 105)
			draw_set_transform(p + Vector2(0, -24), 0.0, Vector2(1.0, 0.4))
			draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(1, 1, 1, 1.0 - r / 105), 3)
			draw_set_transform(Vector2.ZERO)
		for k: int in range(12):
			var u: float = fposmod(t + k / 12.0, 1.0)
			draw_circle(p + Vector2((k % 3 - 1) * u * 60, -30 - sin(u * PI) * 110), 5, Color("d5f3ff"))
		for x: float in [-190.0, 140.0]:
			box(p.x + x, p.y - 10, 60, 12, Color("8b5a2b"))
			box(p.x + x, p.y - 36, 60, 10, Color("8b5a2b"))
	else:
		box(p.x - 150, p.y - 210, 300, 210, c)
		box(p.x + 150, p.y - 190, 34, 190, c.darkened(0.35))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-170, -205), p + Vector2(-110, -285), p + Vector2(120, -285), p + Vector2(190, -205)]), c.darkened(0.2))
		for k: int in range(4):
			box(p.x - 125 + k * 70, p.y - 160, 44, 44, Color("bfe8ff"))
		for k: int in range(10):
			box(p.x - 150 + k * 30, p.y - 100, 30, 22, Color.WHITE if k % 2 == 0 else c.darkened(0.15))
		box(p.x - 28, p.y - 72, 56, 72, Color("4a2e1f"))
		draw_circle(p + Vector2(16, -36), 4, Color.GOLD)
	box(p.x - 100, p.y - 204, 200, 34, Color("1d2430"))
	draw_string(ThemeDB.fallback_font, p + Vector2(-100, -179), D.NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Color.WHITE)

func _draw_lights() -> void:
	lights.draw_rect(Rect2(Vector2.ZERO, MAP), Color(0.03, 0.05, 0.2, night * 0.55))
	for p: Vector2 in lamp_spots():
		for k: int in range(3):
			lights.draw_circle(p + Vector2(0, -104), 30 + k * 30, Color(1, 0.85, 0.4, night * 0.11))
	for i: int in range(1, D.POS.size()):
		for k: int in range(4):
			lights.draw_rect(Rect2(D.POS[i] + Vector2(-125 + k * 70, -160), Vector2(44, 44)), Color(1, 0.85, 0.35, night))
	var tp: Vector2 = D.POS[target()]
	lights.draw_circle(tp + Vector2(0, -320 + sin(t * 4) * 10), 18, Color.GOLD)
	var away: Vector2 = tp - player
	if away.length() > 250:
		var a: Vector2 = away.normalized()
		var o: Vector2 = player + a * 110
		lights.draw_colored_polygon(PackedVector2Array([o + a * 30, o + a.orthogonal() * 18, o - a.orthogonal() * 18]), Color.GOLD)
	_draw_extra_lights()
	for f: Dictionary in fx:
		var c: Color = f["c"]
		c.a = minf(1.0, float(f["life"]))
		if str(f["text"]) == "":
			lights.draw_circle(f["p"], 6, c)
		else:
			lights.draw_string(ThemeDB.fallback_font, f["p"], str(f["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, c)

# Traffic Lights & Weather
for rx: float in ROAD_X:
for ry: float in ROAD_Y:
var lp: Vector2 = Vector2(rx + 84.0, ry - 84.0)
lights.draw_rect(Rect2(lp + Vector2(-4, -36), Vector2(8, 38)), Color("262b33"))
lights.draw_rect(Rect2(lp + Vector2(-10, -64), Vector2(20, 42)), Color("11151b"))
lights.draw_circle(lp + Vector2(0, -54), 4.0, Color("f04444") if traffic_state == 0 else Color("4a2020"))
lights.draw_circle(lp + Vector2(0, -43), 4.0, Color("ffd34d") if traffic_state == 1 else Color("4a3f1a"))
lights.draw_circle(lp + Vector2(0, -32), 4.0, Color("4ce08a") if traffic_state == 2 else Color("1d452e"))
if weather == "Light Rain":
for rp: Vector2 in rain_drops:
lights.draw_line(rp, rp + Vector2(7, 16), Color(0.75, 0.88, 1.0, 0.55), 1.8)

func bank_move(amount: int) -> void:
 if amount > 0 and int(s["coins"]) >= amount:
  s["coins"] = int(s["coins"]) - amount
  s["bank"] = int(s.get("bank", 0)) + amount
 elif amount < 0 and int(s.get("bank", 0)) >= -amount:
  s["bank"] = int(s.get("bank", 0)) + amount
  s["coins"] = int(s["coins"]) - amount
 else:
  return
 D.save(s)
 hud.refresh()

func daily_skill_reward() -> void:
 var day_now: int = int(s.get("day", 1))
 if int(s.get("bonus_day", 0)) < day_now:
  var reward: int = int(s.get("earned_today", 0)) / 20
  if reward > 0:
   s["coins"] = int(s["coins"]) + reward
   pop("+%d Skill Bonus" % reward, Color.GOLD)
  s["bonus_day"] = day_now
  s["earned_today"] = 0
  D.save(s)

func interact_place(index: int) -> void:
 if index < 0 or index >= D.NAMES.size(): return
 if index == 8:
  s["day"] = int(s.get("day", 1)) + 1
  s["energy"] = max_energy()
  s["hunger"] = 100
  daily_skill_reward()
 elif index == 9:
  s["health"] = 100
  s["mood"] = mini(100, int(s["mood"]) + 20)
 elif index == 10:
  s["xp"] = int(s["xp"]) + 20
 elif index == 11:
  s["fitness"] = int(s.get("fitness", 0)) + 1
  s["xp"] = int(s["xp"]) + 25
  s["coins"] = int(s["coins"]) + 15
 else:
  do_mission()
 D.save(s)
 hud.refresh()
