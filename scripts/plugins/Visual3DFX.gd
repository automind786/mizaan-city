extends "res://scripts/plugins/PluginBase.gd"

# Effects world ke upar aur UI ke neeche. BTN_Y se button ki height badlo
const FX_LAYER: int = 1
const BTN_Y: float = 235.0
const NAMES: Array[String] = ["3D FX: Ultra", "3D FX: Soft", "3D FX: Off"]
const POWER: Array[float] = [1.0, 0.55, 0.0]
var mode: int = 0
var t: float = 0.0
var fx: Control
var button: Button
var soft: GradientTexture2D

func _ready() -> void:
	setup_ui(94)
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	soft = GradientTexture2D.new()
	soft.gradient = grad
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var under: CanvasLayer = CanvasLayer.new()
	under.layer = FX_LAYER
	add_child(under)
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.draw.connect(_draw_fx)
	button = make_button(root, "", _cycle)
	button.custom_minimum_size = Vector2(110, 48)
	button.add_theme_font_size_override("font_size", 16)
	button.position = Vector2(root.size.x - 122, BTN_Y)
	mode = int(load_state("visual", {"mode": 0})["mode"]) % NAMES.size()
	_apply()

func _cycle() -> void:
	mode = (mode + 1) % NAMES.size()
	save_state("visual", {"mode": mode})
	_apply()

func _apply() -> void:
	button.text = NAMES[mode]
	fx.visible = mode != 2
	fx.queue_redraw()

func _process(delta: float) -> void:
	t += delta
	if mode != 2:
		fx.queue_redraw()

func _weather() -> int:
	var hud: Node = plugin("MzHUD")
	if hud == null:
		return 0
	return int(hud.get("weather"))

func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, near: Color, far: Color) -> void:
	fx.draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([near, near, far, far]))

func _glow(p: Vector2, size: Vector2, color: Color) -> void:
	fx.draw_texture_rect(soft, Rect2(p - size * 0.5, size), false, color)

func _draw_fx() -> void:
	var sz: Vector2 = fx.size
	var k: float = sz.x / 720.0
	var power: float = POWER[mode]
	var hour: int = int(Time.get_time_dict_from_system()["hour"])
	var night: bool = hour < 5 or hour >= 19
	var weather: int = _weather()
	var light: Color = Color(0.45, 0.6, 1.0)
	if not night:
		if hour < 10:
			light = Color(1.0, 0.82, 0.45)
		elif hour < 16:
			light = Color(1.0, 0.98, 0.9)
		else:
			light = Color(1.0, 0.55, 0.3)
	_shadows(sz, k, power, night)
	_rays(sz, k, power, light, weather)
	if night and weather != 2:
		_fireflies(sz, k, power)
	elif not night and weather == 0:
		_pollen(sz, k, power)
	if weather > 0:
		_leaves(sz, k, power)
	_vignette(sz, k, power, light)

func _shadows(sz: Vector2, k: float, power: float, night: bool) -> void:
	var alpha: float = (0.07 if night else 0.16) * power
	for i: int in 4:
		var size: Vector2 = Vector2(430.0 + i * 60.0, 230.0 + i * 25.0) * k
		var x: float = fposmod(i * 310.0 * k + t * (14.0 + i * 5.0) * k, sz.x + size.x) - size.x * 0.5
		var y: float = sz.y * (0.18 + i * 0.22) + sin(t * 0.1 + i) * 30.0 * k
		_glow(Vector2(x, y), size, Color(0.02, 0.05, 0.12, alpha))

func _rays(sz: Vector2, k: float, power: float, light: Color, weather: int) -> void:
	var strength: float = power * (0.35 if weather == 2 else 1.0)
	for i: int in 4:
		var x: float = (i * 190.0 - 120.0 + sin(t * 0.15 + i * 2.0) * 35.0) * k
		var w: float = (50.0 + (i % 2) * 55.0) * k
		var alpha: float = (0.12 + 0.04 * sin(t * 0.5 + i * 1.7)) * strength
		var slant: Vector2 = Vector2(sz.y * 0.45, sz.y * 0.85)
		var a: Vector2 = Vector2(x, 0)
		var b: Vector2 = Vector2(x + w, 0)
		_quad(a, b, b + slant + Vector2(w, 0), a + slant, Color(light, alpha), Color(light, 0.0))

func _pollen(sz: Vector2, k: float, power: float) -> void:
	for i: int in int(40 * power):
		var x: float = fposmod(i * 173.0 * k + t * (6.0 + i % 5) * k + sin(t * 0.7 + i) * 18.0 * k, sz.x)
		var y: float = fposmod(i * 311.0 * k - t * (8.0 + i % 7) * k, sz.y)
		var alpha: float = 0.35 + 0.3 * sin(t * 1.5 + i)
		_glow(Vector2(x, y), Vector2.ONE * (8.0 + i % 4 * 2.0) * k, Color(1.0, 0.85, 0.35, alpha))

func _fireflies(sz: Vector2, k: float, power: float) -> void:
	for i: int in int(22 * power):
		var home: Vector2 = Vector2(fposmod(i * 197.0, 720.0) * k, sz.y * (0.3 + fposmod(i * 0.137, 0.65)))
		var p: Vector2 = home + Vector2(sin(t * 0.45 + i * 1.3), cos(t * 0.6 + i * 2.1)) * 45.0 * k
		var pulse: float = 0.5 + 0.5 * sin(t * 2.2 + i * 1.9)
		_glow(p, Vector2.ONE * 34.0 * k, Color(1.0, 0.9, 0.25, 0.4 * pulse))
		fx.draw_circle(p, 2.5 * k, Color(1.0, 1.0, 0.65, 0.3 + 0.7 * pulse))

func _leaves(sz: Vector2, k: float, power: float) -> void:
	for i: int in int(14 * power):
		var p: Vector2 = Vector2(fposmod(i * 139.0 * k + t * (110.0 + i * 6.0) * k, sz.x + 60.0) - 30.0, fposmod(i * 263.0 * k + t * (55.0 + i * 3.0) * k, sz.y))
		p.x += sin(t * 2.0 + i) * 20.0 * k
		var angle: float = t * (1.5 + i % 3) + i
		var long: Vector2 = Vector2.from_angle(angle) * 10.0 * k
		var side: Vector2 = long.orthogonal() * (0.25 + 0.25 * absf(sin(t * 3.0 + i)))
		fx.draw_colored_polygon(PackedVector2Array([p + long, p + side, p - long, p - side]), Color(0.35, 0.65, 0.25, 0.85))
	for i: int in int(18 * power):
		var p: Vector2 = Vector2(fposmod(i * 227.0 * k + t * 320.0 * k, sz.x), fposmod(i * 149.0 * k + t * 140.0 * k, sz.y))
		fx.draw_line(p, p + Vector2(34, 15) * k, Color(1, 1, 1, 0.16), 1.5 * k)

func _vignette(sz: Vector2, k: float, power: float, light: Color) -> void:
	var dark: Color = Color(0.0, 0.01, 0.05, 0.45 * power)
	var none: Color = Color(dark, 0.0)
	var e: float = 110.0 * k
	var tl: Vector2 = Vector2.ZERO
	var tr: Vector2 = Vector2(sz.x, 0)
	var br: Vector2 = sz
	var bl: Vector2 = Vector2(0, sz.y)
	_quad(tl, tr, tr + Vector2(-e, e), tl + Vector2(e, e), dark, none)
	_quad(tr, br, br + Vector2(-e, -e), tr + Vector2(-e, e), dark, none)
	_quad(br, bl, bl + Vector2(e, -e), br + Vector2(-e, -e), dark, none)
	_quad(bl, tl, tl + Vector2(e, e), bl + Vector2(e, -e), dark, none)
	# Door wali jagah par halki dhund, depth ke liye
	var haze: Color = light.lerp(Color.WHITE, 0.4)
	var h: Vector2 = Vector2(0, sz.y * 0.3)
	_quad(tl, tr, tr + h, tl + h, Color(haze, 0.14 * power), Color(haze, 0.0))
