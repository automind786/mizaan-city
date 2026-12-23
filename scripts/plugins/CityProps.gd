extends Node2D

# WORLD coordinates: inhe apne map ke chowk / footpath ke hisaab se badlo
const LIGHTS: Array[Vector2] = [Vector2(180, 420), Vector2(540, 860)]
const SCOOTERS: Array[Vector2] = [Vector2(90, 640), Vector2(620, 520)]
const BENCHES: Array[Vector2] = [Vector2(110, 960), Vector2(600, 300)]
var t: float = 0.0

func _ready() -> void:
	z_index = 20

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	for p: Vector2 in BENCHES:
		draw_rect(Rect2(p, Vector2(56, 8)), Color("8b5a2b"))
		draw_rect(Rect2(p + Vector2(0, 12), Vector2(56, 10)), Color("a9713a"))
		for x: int in [4, 46]:
			draw_rect(Rect2(p + Vector2(x, 22), Vector2(6, 12)), Color("333333"))
	for p: Vector2 in SCOOTERS:
		for x: int in [0, 40]:
			draw_circle(p + Vector2(x, 20), 9.0, Color("222222"))
		draw_rect(Rect2(p + Vector2(2, 2), Vector2(30, 14)), Color("d9483b"))
		draw_line(p + Vector2(40, 20), p + Vector2(34, -8), Color("999999"), 4.0)
		draw_line(p + Vector2(28, -8), p + Vector2(42, -8), Color("222222"), 4.0)
	for i: int in LIGHTS.size():
		var p: Vector2 = LIGHTS[i]
		var phase: float = fposmod(t + i * 5.0, 10.0)
		var active: int = 2 if phase < 4.5 else (1 if phase < 6.0 else 0)
		draw_rect(Rect2(p + Vector2(-3, 0), Vector2(6, 50)), Color("444444"))
		draw_rect(Rect2(p + Vector2(-11, -56), Vector2(22, 58)), Color("1c1c1c"))
		var colors: Array[Color] = [Color.RED, Color.YELLOW, Color.GREEN]
		for j: int in 3:
			var c: Color = colors[j] if j == active else colors[j].darkened(0.75)
			draw_circle(p + Vector2(0, -45 + j * 18), 7.0, c)
	_draw_sky()

# Clouds aur birds screen ke saath rehte hain, camera chale tab bhi
func _draw_sky() -> void:
	var inv: Transform2D = get_canvas_transform().affine_inverse()
	var k: float = inv.get_scale().x
	var sz: Vector2 = get_viewport_rect().size
	for i: int in 3:
		var p: Vector2 = Vector2(fposmod(i * 290.0 + t * (10.0 + i * 4.0), sz.x + 200.0) - 100.0, sz.y * (0.08 + i * 0.07))
		for off: Vector2 in [Vector2.ZERO, Vector2(34, -12), Vector2(68, 0)]:
			draw_circle(inv * (p + off), 28.0 * k, Color(1, 1, 1, 0.3))
	for i: int in 4:
		var p: Vector2 = Vector2(fposmod(t * 55.0 + i * 34.0, sz.x + 300.0) - 150.0, sz.y * 0.18 + (i % 2) * 22.0)
		var flap: float = sin(t * 8.0 + i) * 7.0
		var wing: PackedVector2Array = PackedVector2Array([inv * (p + Vector2(-11, -flap)), inv * p, inv * (p + Vector2(11, -flap))])
		draw_polyline(wing, Color(0.15, 0.15, 0.2), 2.5 * k)
