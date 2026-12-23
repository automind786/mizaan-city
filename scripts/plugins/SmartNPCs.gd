extends Node2D

# WORLD coordinates [start, end]: apni roads / footpaths ke hisaab se badlo
const PATHS: Array[Array] = [
	[Vector2(60, 460), Vector2(660, 460)], [Vector2(660, 720), Vector2(60, 720)],
	[Vector2(60, 1020), Vector2(660, 1020)], [Vector2(220, 450), Vector2(220, 1100)],
	[Vector2(500, 1100), Vector2(500, 450)], [Vector2(640, 900), Vector2(100, 900)],
]
const COLORS: Array[Color] = [Color.CRIMSON, Color.ROYAL_BLUE, Color.SEA_GREEN, Color.ORANGE, Color.MEDIUM_PURPLE, Color.TEAL]
const TIPS: Array[String] = [
	"Assalamu Alaikum! Aaj ka din nek guzre.",
	"Bachat achi aadat hai.",
	"Paani peete rehna, sehat sabse pehle!",
	"Roz thoda seekho, bahut aage jaoge.",
	"Muskurana bhi sadqa hai.",
	"Halal mehnat mein barkat hai.",
]
var t: float = 0.0
var walk: Array[float] = [0.0, 0.3, 0.6, 0.1, 0.5, 0.8]
var talking: int = -1
var talk_left: float = 0.0
var tip: String = ""

func _ready() -> void:
	z_index = 21

func _pos(i: int) -> Vector2:
	var a: Vector2 = PATHS[i][0]
	var b: Vector2 = PATHS[i][1]
	return a.lerp(b, pingpong(walk[i], 1.0))

func _process(delta: float) -> void:
	t += delta
	talk_left -= delta
	if talk_left <= 0.0:
		talking = -1
	for i: int in PATHS.size():
		if i != talking:
			var a: Vector2 = PATHS[i][0]
			var b: Vector2 = PATHS[i][1]
			walk[i] += delta * (35.0 + i * 4.0) / a.distance_to(b)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var at: Vector2 = (make_input_local(mb) as InputEventMouseButton).position
	for i: int in PATHS.size():
		if at.distance_to(_pos(i) + Vector2(0, -8)) < 34.0:
			talking = i
			talk_left = 3.5
			tip = TIPS.pick_random()
			get_viewport().set_input_as_handled()
			return

func _draw() -> void:
	for i: int in PATHS.size():
		var p: Vector2 = _pos(i)
		var step: float = 0.0 if i == talking else sin(t * 9.0 + i) * 6.0
		draw_circle(p + Vector2(0, 16), 9.0, Color(0, 0, 0, 0.2))
		draw_line(p + Vector2(-3, 4), p + Vector2(-3 + step, 18), Color("2b2b3a"), 4.0)
		draw_line(p + Vector2(3, 4), p + Vector2(3 - step, 18), Color("2b2b3a"), 4.0)
		draw_rect(Rect2(p + Vector2(-8, -14), Vector2(16, 20)), COLORS[i])
		draw_circle(p + Vector2(0, -21), 8.0, Color("d9a577"))
	if talking >= 0:
		var width: float = get_viewport_rect().size.x
		var p: Vector2 = _pos(talking)
		var box: Vector2 = Vector2(clampf(p.x - 140.0, 8.0, maxf(8.0, width - 288.0)), p.y - 130.0)
		draw_rect(Rect2(box, Vector2(280, 92)), Color(1, 1, 1, 0.95))
		draw_multiline_string(ThemeDB.fallback_font, box + Vector2(12, 30), tip, HORIZONTAL_ALIGNMENT_CENTER, 256.0, 21, 3, Color("1a1a1a"))
