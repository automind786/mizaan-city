extends Node2D
class_name MizaanV7Game

const D: Script = preload("res://scripts/v7/Data.gd")
const SfxScript: Script = preload("res://scripts/v7/Sfx.gd")
const MAP: Vector2 = Vector2(3200.0, 4400.0)
const ROAD_X: Array[float] = [640.0, 1280.0, 1920.0, 2560.0]
const ROAD_Y: Array[float] = [880.0, 1760.0, 2640.0, 3520.0]

var data: Dictionary = {}
var cam: Camera2D
var hud: CanvasLayer
var sfx: MizaanV7Sfx
var joy_active: bool = false
var joy_origin: Vector2 = Vector2.ZERO
var joy_current: Vector2 = Vector2.ZERO
var joy_pointer: int = -1
var player: Vector2 = Vector2(1600, 2100)
var facing: Vector2 = Vector2.DOWN
var walk_phase: float = 0.0
var elapsed: float = 0.0
var clock_accum: float = 0.0
var weather_accum: float = 0.0
var traffic_accum: float = 0.0
var traffic_state: int = 0
var rain: Array[Vector2] = []
var clouds: Array[Vector2] = []
var effects: Array[Dictionary] = []
var message: String = "Mizaan City mein khush-aamdeed! Apni manzil chunein."
var selected_place: int = 0
var modal_open: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var npc_positions: Array[Vector2] = []
var car_offsets: Array[float] = []
var outfit_colors: Array[Color] = [Color("ff7043"),Color("3478c8"),Color("7d55b5"),Color("2c9b78"),Color("d5a52b")]

func _ready() -> void:
	rng.randomize()
	data = D.load_data()
	player = Vector2(float(data.get("player_x",1600.0)), float(data.get("player_y",2100.0))).clamp(Vector2(30,30), MAP - Vector2(30,30))
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(MAP.x)
	cam.limit_bottom = int(MAP.y)
	add_child(cam)
	cam.make_current()
	sfx = SfxScript.new() as MizaanV7Sfx
	sfx.enabled = bool(data.get("sound", true))
	add_child(sfx)
	for i: int in range(44):
		rain.append(Vector2(rng.randf_range(0, MAP.x), rng.randf_range(0, MAP.y)))
	for i: int in range(7):
		clouds.append(Vector2(rng.randf_range(0,MAP.x), rng.randf_range(0,MAP.y)))
	for i: int in range(14):
		npc_positions.append(Vector2(rng.randf_range(100,MAP.x-100),rng.randf_range(150,MAP.y-150)))
	for i: int in range(14):
		car_offsets.append(rng.randf_range(0,MAP.x))
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var ui_script: Script = load("res://scripts/v7/Hud.gd") as Script
	hud = ui_script.new() as CanvasLayer
	layer.add_child(hud)
	hud.call("setup", self)
	_save()

func _process(delta: float) -> void:
	elapsed += delta
	clock_accum += delta
	weather_accum += delta
	traffic_accum += delta
	while clock_accum >= 0.125:
		clock_accum -= 0.125
		_tick_clock()
	if weather_accum >= 55.0:
		weather_accum = 0.0
		var choices: Array[String] = ["Sunny","Breezy","Light Rain"]
		data["weather"] = choices[rng.randi_range(0,2)]
	if traffic_accum >= 5.0:
		traffic_accum = 0.0
		traffic_state = (traffic_state + 1) % 3
	_move_player(delta)
	_update_world(delta)
	cam.position = player
	if hud != null:
		hud.call("refresh", data, message, _near_place())
	queue_redraw()

func _move_player(delta: float) -> void:
	var direction: Vector2 = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	direction += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if joy_active:
		var drag: Vector2 = joy_current - joy_origin
		if drag.length() > 10.0:
			direction = drag / 92.0
	if modal_open:
		direction = Vector2.ZERO
	if direction.length() > 0.12:
		direction = direction.limit_length(1.0)
		player = (player + direction * (245.0 + float(int(data.get("up_speed",0)) * 28)) * delta).clamp(Vector2(30,30),MAP-Vector2(30,30))
		facing = direction
		walk_phase += delta * 12.0
	else:
		walk_phase = lerpf(walk_phase, 0.0, delta * 5.0)

func _unhandled_input(event: InputEvent) -> void:
	if modal_open:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and joy_pointer == -1:
			joy_pointer = touch.index
			joy_active = true
			joy_origin = touch.position
			joy_current = touch.position
		elif not touch.pressed and touch.index == joy_pointer:
			joy_pointer = -1
			joy_active = false
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == joy_pointer:
			joy_current = drag.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		joy_active = event.pressed
		joy_origin = event.position
		joy_current = event.position
	elif event is InputEventMouseMotion and joy_active:
		joy_current = event.position

func _update_world(delta: float) -> void:
	if joy_active and joy_pointer == -1 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		joy_active = false
	if str(data["weather"]) == "Light Rain":
		for i: int in range(rain.size()):
			var p: Vector2 = rain[i] + Vector2(75.0, 235.0) * delta
			if p.y > MAP.y or p.x > MAP.x:
				p = Vector2(rng.randf_range(-80,MAP.x-100),rng.randf_range(-180,-20))
			rain[i] = p
	for i: int in range(clouds.size()):
		clouds[i].x = fposmod(clouds[i].x + delta * (8.0 + float(i % 4)), MAP.x)
	for i: int in range(npc_positions.size()):
		var p: Vector2 = npc_positions[i]
		p.x += sin(elapsed * 0.7 + float(i)) * delta * 18.0
		p.y += cos(elapsed * 0.5 + float(i) * 2.0) * delta * 9.0
		npc_positions[i] = p.clamp(Vector2(50,50),MAP-Vector2(50,50))
	for i: int in range(effects.size()):
		effects[i]["p"] = Vector2(effects[i]["p"]) + Vector2(effects[i]["v"]) * delta
		effects[i]["life"] = float(effects[i]["life"]) - delta
	effects = effects.filter(func(item: Dictionary) -> bool: return float(item["life"]) > 0.0)

func _tick_clock() -> void:
	var minute: int = int(data["minute"]) + 1
	if minute >= 1440:
		minute = 0
		data["day"] = int(data["day"]) + 1
		_apply_daily_bonus()
	data["minute"] = minute
	data["hunger"] = maxf(0.0,float(data["hunger"])-0.012)
	data["energy"] = maxf(0.0,float(data["energy"])-0.004)
	if minute % 10 == 0:
		_save()

func _apply_daily_bonus() -> void:
	var day: int = int(data["day"])
	var last: int = int(data.get("interest_day",1))
	if day > last:
		var earned: int = int(data.get("daily_earned",0))
		var bonus: int = int(floor(float(earned) * 0.05))
		data["coins"] = int(data["coins"]) + bonus
		data["daily_earned"] = 0
		data["interest_day"] = day
		message = "Daily skill bonus: aaj ki earned coins ka 5% (+%d)." % bonus

func _near_place() -> int:
	for i: int in range(D.POSITIONS.size()):
		if player.distance_to(D.POSITIONS[i] + Vector2(0,65)) < 185.0:
			return i
	return -1

func choose_place(index: int) -> void:
	if index < 0 or index >= D.PLACES.size():
		return
	selected_place = index
	var dist: float = player.distance_to(D.POSITIONS[index]) / 10.0
	message = "%s selected • %.0f m door. Arrow follow karein." % [D.PLACES[index],dist]

func interact() -> void:
	var index: int = _near_place()
	if index < 0:
		message = "Kisi place ke paas jaakar Interact dabayein."
		return
	visit_place(index)

func visit_place(index: int) -> void:
	var name: String = D.PLACES[index]
	match name:
		"PARK":
			data["mood"] = minf(100.0,float(data["mood"])+25.0)
			message = "Park break: Mood better! Thodi fresh energy bhi mili."
			_reward(8,10)
		"WORKSHOP":
			_reward(18,15)
			message = "Workshop skill practice complete. XP aur coins mile!"
		"BANK":
			message = "Bank: balance %d coins. Deposit ya withdraw karein." % int(data["bank"])
		"MARKET","CAFE":
			var cost: int = 25 if name == "MARKET" else 30
			if int(data["coins"]) >= cost:
				data["coins"] = int(data["coins"])-cost
				data["hunger"] = 100.0
				data["energy"] = minf(150.0,float(data["energy"])+15.0)
				message = "Meal/snack liya. Hunger restore ho gayi."
			else:
				message = "Food ke liye coins kam hain. Mission complete karein."
		"LIBRARY":
			data["mood"] = minf(100.0,float(data["mood"])+8.0)
			_reward(15,12)
			message = "Reading session! Knowledge XP earned."
		"GYM":
			data["fitness"] = int(data["fitness"])+1
			data["energy"] = maxf(0.0,float(data["energy"])-8.0)
			_reward(12,10)
			message = "Gym challenge complete. Fitness point +1."
		"TECH_HUB":
			_reward(28,20)
			message = "Tech Hub project complete. Coding XP earned!"
		"HOME":
			data["energy"] = 150.0
			data["hunger"] = minf(100.0,float(data["hunger"])+35.0)
			_advance_day()
			message = "Ghar par aaram! Energy full, agla din shuru."
		"CLINIC":
			data["health"] = 100.0
			data["mood"] = minf(100.0,float(data["mood"])+10.0)
			message = "Health check complete. Sehat aur mood fresh!"
		"SCHOOL":
			_reward(35,8)
			message = "Lesson complete! Learning XP earned."
		"STADIUM":
			data["fitness"] = int(data["fitness"])+2
			data["energy"] = maxf(0.0,float(data["energy"])-10.0)
			_reward(25,15)
			message = "Stadium fitness challenge complete!"
	_save()
	_pop("+XP / Coins",Color("ffe082"))
	_burst()

func complete_mission() -> void:
	var near_index: int = _near_place()
	var mission: Array = D.MISSIONS[posmod(int(data["mission"]),D.MISSIONS.size())]
	if near_index != int(mission[0]):
		message = "Mission place: %s. Wahan pahunchkar Mission Complete karein." % D.PLACES[int(mission[0])]
		return
	if float(data["energy"]) < 10.0:
		message = "Energy kam hai. HOME ya PARK jaakar rest karein."
		return
	var old_level: int = 1 + int(data["xp"]) / 100
	data["energy"] = maxf(0.0,float(data["energy"])-10.0)
	var mission_xp: int=int(30.0*(1.0+0.2*float(data.get("up_xp",0))))
	data["xp"] = int(data["xp"])+mission_xp
	data["coins"] = int(data["coins"])+20
	data["daily_earned"] = int(data.get("daily_earned",0))+20
	data["mood"] = minf(100.0,float(data["mood"])+4.0)
	data["total_missions_done"] = int(data["total_missions_done"])+1
	data["best_coins"] = maxi(int(data.get("best_coins",0)), int(data["coins"]))
	if sfx != null:
		sfx.tone([523.0,659.0,784.0])
	data["mission"] = (int(data["mission"])+1)%D.MISSIONS.size()
	var new_level: int = 1 + int(data["xp"]) / 100
	message = "Mission complete! +%d XP, +20 coins." % mission_xp
	_pop("+%d XP" % mission_xp,Color("8de8ff"))
	_pop("+20 Coins",Color("ffe082"))
	_burst()
	if new_level > old_level:
		message += " LEVEL UP!"
		_pop("LEVEL UP!",Color.WHITE)
		_burst()
	_save()

func _reward(xp: int, coins: int) -> void:
	data["xp"] = int(data["xp"])+xp
	data["coins"] = int(data["coins"])+coins
	data["daily_earned"] = int(data.get("daily_earned",0))+coins
	data["mood"] = minf(100.0,float(data["mood"])+2.0)
	data["best_coins"] = maxi(int(data.get("best_coins",0)), int(data["coins"]))
	if sfx != null:
		sfx.tone([660.0, 880.0])

func buy_upgrade(key: String) -> void:
	if not ["up_speed", "up_energy", "up_xp"].has(key):
		return
	var current: int = int(data.get(key, 0))
	var cost: int = 60 * (current + 1)
	if current >= 5 or int(data["coins"]) < cost:
		message = "Coins kam hain ya upgrade MAX hai."
		return
	data["coins"] = int(data["coins"]) - cost
	data[key] = current + 1
	message = "Upgrade unlocked: %s Lv.%d" % [key, current + 1]
	_save()
	if sfx != null: sfx.tone([659.0, 880.0])

func max_energy() -> float:
	return 100.0 + float(int(data.get("up_energy", 0)) * 10 + int(data.get("fitness", 0)) * 2)

func deposit(amount: int) -> void:
	if amount <= 0 or amount > int(data["coins"]):
		message = "Deposit amount ya wallet balance check karein."
		return
	data["coins"] = int(data["coins"])-amount
	data["bank"] = int(data["bank"])+amount
	message = "%d coins bank mein jama." % amount
	_save()

func withdraw(amount: int) -> void:
	if amount <= 0 or amount > int(data["bank"]):
		message = "Withdraw amount ya bank balance check karein."
		return
	data["bank"] = int(data["bank"])-amount
	data["coins"] = int(data["coins"])+amount
	message = "%d coins wallet mein aaye." % amount
	_save()

func set_outfit(index: int) -> void:
	data["outfit"] = posmod(index,outfit_colors.size())
	message = "Outfit color updated."
	_save()

func toggle_sound() -> void:
	data["sound"] = not bool(data["sound"])
	if sfx != null:
		sfx.enabled = bool(data["sound"])
		if sfx.enabled: sfx.tone([700.0])
	message = "Sound " + ("ON" if bool(data["sound"]) else "OFF")
	_save()

func _advance_day() -> void:
	data["day"] = int(data["day"])+1
	data["minute"] = 420
	_apply_daily_bonus()

func _save() -> void:
	data["player_x"] = player.x
	data["player_y"] = player.y
	D.save_data(data)

func _pop(label: String, color: Color) -> void:
	effects.append({"p":player+Vector2(-30,-100),"v":Vector2(0,-48),"life":1.6,"text":label,"color":color})

func _burst() -> void:
	for i: int in range(22):
		effects.append({"p":player+Vector2(0,-35),"v":Vector2.from_angle(TAU*float(i)/22.0)*rng.randf_range(55,170),"life":0.8,"text":"","color":Color.from_hsv(rng.randf(),0.65,1.0)})

func _draw() -> void:
	var minute: float = float(data["minute"])
	var daylight: float = clampf(sin(minute/1440.0*TAU-PI*0.5)*0.5+0.5,0.10,1.0)
	draw_rect(Rect2(Vector2.ZERO,MAP),Color("78a95c"))
	# Grass patches and sidewalk/avenue grid.
	for i: int in range(340):
		var p: Vector2 = Vector2(float((i*397)%3200),float((i*631)%4400))
		draw_rect(Rect2(p,Vector2(24,20)),Color("83b966"))
	for x: float in ROAD_X:
		draw_rect(Rect2(x-94,0,188,MAP.y),Color("c5c1b7"))
		draw_rect(Rect2(x-68,0,136,MAP.y),Color("3b4149"))
		for j: int in range(56):
			draw_rect(Rect2(x-3,float(j)*82,6,42),Color("e8d56a"))
	for y: float in ROAD_Y:
		draw_rect(Rect2(0,y-94,MAP.x,188),Color("c5c1b7"))
		draw_rect(Rect2(0,y-68,MAP.x,136),Color("3b4149"))
		for j: int in range(52):
			draw_rect(Rect2(float(j)*82,y-3,42,6),Color("e8d56a"))
		for x: float in ROAD_X:
			for k: int in range(6):
				draw_rect(Rect2(x-60+float(k)*21,y-132,12,60),Color.WHITE)
	# Parks, trees, benches and buildings.
	for i: int in range(68):
		var tx: float = 110.0+float((i*337)%2980)
		var ty: float = 150.0+float((i*557)%4100)
		var blocked: bool = false
		for rx: float in ROAD_X:
			if absf(tx-rx)<115.0: blocked=true
		for ry: float in ROAD_Y:
			if absf(ty-ry)<115.0: blocked=true
		if not blocked:
			_draw_tree(Vector2(tx,ty),i)
	for i: int in range(D.PLACES.size()):
		_draw_place(i,D.POSITIONS[i])
	# Pedestrians.
	for i: int in range(npc_positions.size()):
		_draw_person(npc_positions[i],Color.from_hsv(float(i)/float(npc_positions.size()),0.48,0.86),false,i)
	# Traffic with stop-at-red behavior near intersections.
	for i: int in range(car_offsets.size()):
		var horizontal: bool = i%2==0
		var lane: int = i%4
		var p: Vector2
		if horizontal:
			var y: float = ROAD_Y[lane]
			var speed: float = 95.0+float(i%3)*18.0
			var x: float = fposmod(car_offsets[i]+elapsed*speed,MAP.x)
			var nearest_x: float = ROAD_X[0]
			for rx: float in ROAD_X:
				if absf(x-rx)<absf(x-nearest_x): nearest_x=rx
			if traffic_state==0 and absf(x-nearest_x)<105.0: x=nearest_x-105.0
			p=Vector2(x,y+(18.0 if i%4<2 else -18.0))
		else:
			var x: float = ROAD_X[lane]
			var speed: float = 90.0+float(i%4)*14.0
			var y: float = fposmod(car_offsets[i]+elapsed*speed,MAP.y)
			var nearest_y: float = ROAD_Y[0]
			for ry: float in ROAD_Y:
				if absf(y-ry)<absf(y-nearest_y): nearest_y=ry
			if traffic_state==0 and absf(y-nearest_y)<100.0: y=nearest_y-100.0
			p=Vector2(x+(18.0 if i%4<2 else -18.0),y)
		_draw_car(p,horizontal,i)
	# Traffic signals at each major junction: red, yellow, green cycle.
	for rx: float in ROAD_X:
		for ry: float in ROAD_Y:
			_draw_traffic_light(Vector2(rx+92.0,ry-88.0))
	# Player and target direction.
	_draw_person(player,outfit_colors[int(data["outfit"])%outfit_colors.size()],true,0)
	var target_index: int = int(D.MISSIONS[posmod(int(data["mission"]),D.MISSIONS.size())][0])
	var target_pos: Vector2 = D.POSITIONS[target_index]
	var direction: Vector2 = player.direction_to(target_pos)
	if player.distance_to(target_pos)>220.0:
		var tip: Vector2 = player+direction*145.0
		draw_colored_polygon(PackedVector2Array([tip,tip-direction*28.0+direction.orthogonal()*18.0,tip-direction*28.0-direction.orthogonal()*18.0]),Color.GOLD)
	# Night tint follows game clock smoothly.
	draw_rect(Rect2(Vector2.ZERO,MAP),Color(0.025,0.04,0.13,(1.0-daylight)*0.53))
	if daylight<0.45:
		for i: int in range(D.PLACES.size()):
			draw_circle(D.POSITIONS[i]+Vector2(0,-245),95,Color(1.0,0.82,0.38,0.045))
	# Weather overlays.
	if str(data["weather"])=="Light Rain":
		for drop: Vector2 in rain:
			draw_line(drop,drop+Vector2(8,17),Color(0.72,0.85,1.0,0.72),2.0)
		for i: int in range(16):
			var puddle: Vector2=Vector2(float((i*191)%3200),float((i*263)%4400))
			var r: float=fposmod(elapsed*26.0+float(i*13),42.0)
			draw_arc(puddle,r,0,TAU,20,Color(0.75,0.87,0.96,0.38),1.5)
	elif str(data["weather"])=="Breezy":
		for i: int in range(10):
			var p: Vector2=Vector2(fposmod(elapsed*75.0+float(i*311),MAP.x),fposmod(float(i*401),MAP.y))
			draw_line(p,p+Vector2(28,0),Color(1,1,1,0.25),2.0)
	# Floating reward and particle popups.
	for item: Dictionary in effects:
		var color: Color=item["color"]
		color.a=clampf(float(item["life"]),0.0,1.0)
		if str(item["text"]).is_empty():
			draw_circle(item["p"],5,color)
		else:
			draw_string(ThemeDB.fallback_font,item["p"],str(item["text"]),HORIZONTAL_ALIGNMENT_LEFT,-1,28,color)
	# Clouds and birds are light decorative layers.
	for i: int in range(clouds.size()):
		var cp: Vector2=clouds[i]
		draw_circle(cp,26,Color(1,1,1,0.17))
		draw_circle(cp+Vector2(26,-6),34,Color(1,1,1,0.17))
		draw_circle(cp+Vector2(54,2),22,Color(1,1,1,0.17))
	for i: int in range(5):
		var bp: Vector2=Vector2(fposmod(elapsed*65.0+float(i*530),MAP.x),fposmod(float(i*790)+sin(elapsed+i)*20.0,MAP.y))
		draw_line(bp,bp+Vector2(8,-5),Color("263b35"),2.0)
		draw_line(bp+Vector2(8,-5),bp+Vector2(16,0),Color("263b35"),2.0)
	# Touch joystick visualization in screen coordinates.
	if joy_active:
		var inv: Transform2D=get_viewport().get_canvas_transform().affine_inverse()
		var origin_world: Vector2=inv*joy_origin
		var current_world: Vector2=inv*joy_current
		draw_set_transform_matrix(get_viewport().get_canvas_transform())
		draw_circle(joy_origin,54,Color(1,1,1,0.18))
		draw_circle(joy_origin+(joy_current-joy_origin).limit_length(92.0),24,Color(1,1,1,0.55))
		draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_tree(p: Vector2, index: int) -> void:
	draw_set_transform(p,0,Vector2(1,0.48))
	draw_circle(Vector2(0,12),42,Color(0,0,0,0.18))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(p+Vector2(-8,-54),Vector2(16,58)),Color("765034"))
	for layer: int in range(3):
		draw_circle(p+Vector2(sin(elapsed*0.8+float(index))*3.0,-70.0-float(layer)*24.0),38.0-float(layer)*7.0,Color("276b3a").lightened(float(layer)*0.13))

func _draw_place(index: int, p: Vector2) -> void:
	var color: Color=D.COLORS[index]
	draw_set_transform(p,0,Vector2(1,0.48))
	draw_circle(Vector2(0,8),154,Color(0,0,0,0.18))
	draw_set_transform(Vector2.ZERO)
	if index==0:
		draw_circle(p+Vector2(0,-12),118,Color("9aa3ad"))
		draw_circle(p+Vector2(0,-16),100,Color("46b4e8"))
		for k: int in range(3):
			var radius: float=fposmod(elapsed*34.0+float(k)*35.0,96.0)
			draw_arc(p+Vector2(0,-16),radius,0,TAU,32,Color(1,1,1,0.65-radius/180.0),3.0)
		for x: float in [-170.0,125.0]:
			draw_rect(Rect2(p+Vector2(x,-5),Vector2(54,10)),Color("8b5a2b"))
			draw_rect(Rect2(p+Vector2(x,-30),Vector2(54,9)),Color("8b5a2b"))
	else:
		draw_rect(Rect2(p+Vector2(-128,-190),Vector2(256,190)),color)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-145,-188),p+Vector2(-90,-260),p+Vector2(105,-260),p+Vector2(145,-188)]),color.darkened(0.22))
		for k: int in range(4):
			draw_rect(Rect2(p+Vector2(-105+float(k)*57,-150),Vector2(38,40)),Color("bfe8ff"))
		draw_rect(Rect2(p+Vector2(-25,-70),Vector2(50,70)),Color("49301f"))
	draw_rect(Rect2(p+Vector2(-110,-184),Vector2(220,32)),Color("1d2430"))
	draw_string(ThemeDB.fallback_font,p+Vector2(-108,-160),D.PLACES[index].replace("_"," "),HORIZONTAL_ALIGNMENT_CENTER,216,19,Color.WHITE)

func _draw_person(p: Vector2, color: Color, is_player: bool, index: int) -> void:
	var step: float=sin(walk_phase if is_player else elapsed*5.0+float(index))*6.0
	draw_set_transform(p,0,Vector2(1,0.38))
	draw_circle(Vector2.ZERO,22,Color(0,0,0,0.28))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(p+Vector2(-11+step,-20),Vector2(9,20)),Color("263248"))
	draw_rect(Rect2(p+Vector2(2-step,-20),Vector2(9,20)),Color("263248"))
	draw_rect(Rect2(p+Vector2(-15,-52),Vector2(30,34)),color)
	draw_circle(p+Vector2(0,-65),15,Color("e8b48a"))
	draw_rect(Rect2(p+Vector2(-15,-81),Vector2(30,9)),Color("33251d"))
	draw_circle(p+Vector2(facing.x*7.0,-65),2.8,Color.BLACK)

func _draw_car(p: Vector2, horizontal: bool, index: int) -> void:
	draw_set_transform(p,0,Vector2(1,0.45))
	draw_circle(Vector2.ZERO,48,Color(0,0,0,0.25))
	draw_set_transform(Vector2.ZERO)
	var rect: Rect2=Rect2(p+Vector2(-42,-25),Vector2(84,42)) if horizontal else Rect2(p+Vector2(-25,-42),Vector2(42,84))
	draw_rect(rect,D.COLORS[(index+1)%D.COLORS.size()])
	draw_rect(Rect2(rect.position+Vector2(12,8),Vector2(22,16)),Color("bfe8ff"))
	draw_circle(p+Vector2(-30,-4),8,Color.BLACK)
	draw_circle(p+Vector2(30,-4),8,Color.BLACK)
	var light: Color=Color("fff0a6") if int(data["minute"])<360 or int(data["minute"])>1080 else Color("ffe5a0")
	draw_circle(p+Vector2(37,-13),4,light)
	draw_circle(p+Vector2(-37,-13),4,Color("e33b38"))

func _draw_traffic_light(p: Vector2) -> void:
	draw_rect(Rect2(p+Vector2(-7,-48),Vector2(14,58)),Color("30343b"))
	draw_rect(Rect2(p+Vector2(-15,-82),Vector2(30,58)),Color("171b22"))
	var red: Color=Color("f04444") if traffic_state==0 else Color("542b30")
	var yellow: Color=Color("ffd34d") if traffic_state==1 else Color("554a2a")
	var green: Color=Color("4ce08a") if traffic_state==2 else Color("254b37")
	draw_circle(p+Vector2(0,-69),6,red)
	draw_circle(p+Vector2(0,-53),6,yellow)
	draw_circle(p+Vector2(0,-37),6,green)

func _draw_lights() -> void:
	pass
