extends Node2D

var _npcs: Array[Dictionary] = []

func _ready() -> void:
	z_index = 2
	# pos, velocity, color, car?
	_add(Vector2(690, 0), Vector2(0, 150), Color("ffd23f"), true)
	_add(Vector2(750, 1900), Vector2(0, -120), Color("4ecdc4"), true)
	_add(Vector2(200, 1310), Vector2(170, 0), Color("ff6b6b"), true)
	_add(Vector2(100, 1190), Vector2(45, 0), Color("f7f7ff"), false)
	_add(Vector2(1300, 1370), Vector2(-38, 0), Color("ffb4a2"), false)
	_add(Vector2(630, 300), Vector2(0, 40), Color("c8b6ff"), false)

func _add(start: Vector2, velocity: Vector2, color: Color, car: bool) -> void:
	_npcs.append({"pos": start, "vel": velocity, "color": color, "car": car})

func _process(delta: float) -> void:
	for npc: Dictionary in _npcs:
		var pos: Vector2 = npc["pos"]
		var vel: Vector2 = npc["vel"]
		pos += vel * delta
		npc["pos"] = Vector2(fposmod(pos.x, 1440.0), fposmod(pos.y, 2560.0))
	queue_redraw()

func _draw() -> void:
	for npc: Dictionary in _npcs:
		var pos: Vector2 = npc["pos"]
		var vel: Vector2 = npc["vel"]
		var color: Color = npc["color"]
		if npc["car"]:
			var body: Vector2 = Vector2(64, 36) if vel.x != 0.0 else Vector2(36, 64)
			draw_rect(Rect2(pos - body / 2.0, body), color)
			draw_rect(Rect2(pos - body / 4.0, body / 2.0), color.darkened(0.5))
		else:
			var bob: float = sin(Time.get_ticks_msec() / 120.0 + pos.x) * 2.0
			draw_circle(pos + Vector2(0, bob), 13.0, color)
			draw_circle(pos + Vector2(0, bob - 15.0), 8.0, Color("8d5a3b"))
