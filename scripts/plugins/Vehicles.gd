extends "res://scripts/plugins/PluginBase.gd"

# Game.gd mein player position ka variable naam yahan add karo
const PLAYER_VARS: Array[String] = ["player_pos", "player_position", "ppos"]
const MODES: Array[String] = ["Ride", "Scooter", "Cycle"]
var mode: int = 0
var fx: Control
var button: Button
var puffs: Array[Vector3] = []
var last: Vector2 = Vector2.ZERO
var facing: float = 1.0
var spin: float = 0.0
var puff_wait: float = 0.0

func _ready() -> void:
	setup_ui(70)
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.draw.connect(_draw_ride)
	button = make_button(root, "Ride", _toggle)
	button.position = Vector2(root.size.x - 122, root.size.y * 0.38 + 160)

func _toggle() -> void:
	mode = (mode + 1) % MODES.size()
	button.text = MODES[mode]
	puffs.clear()
	fx.queue_redraw()

# Player na mile to scooter screen ke neeche dikhta hai
func _anchor() -> Vector2:
	var scene: Node = get_tree().current_scene
	if scene is CanvasItem:
		var xf: Transform2D = (scene as CanvasItem).get_global_transform_with_canvas()
		for n: String in PLAYER_VARS:
			var v: Variant = scene.get(n)
			if v is Vector2:
				var p: Vector2 = v
				return (xf * p) / scale.x
		var node: Node = scene.find_child("Player", true, false)
		if node is Node2D:
			return (node as Node2D).get_global_transform_with_canvas().origin / scale.x
	return Vector2(root.size.x * 0.5, root.size.y - 230.0)

func _process(delta: float) -> void:
	if mode == 0:
		return
	var p: Vector2 = _anchor()
	var moved: float = p.x - last.x
	if absf(moved) > 0.5:
		facing = signf(moved)
	var moving: bool = p.distance_to(last) > 0.5
	last = p
	spin += delta * (14.0 if moving else 4.0)
	puff_wait -= delta
	if puff_wait <= 0.0:
		puff_wait = 0.08 if moving else 0.35
		puffs.append(Vector3(p.x - 30.0 * facing, p.y + 16.0, 0.0))
	for i: int in range(puffs.size() - 1, -1, -1):
		puffs[i] += Vector3(-40.0 * facing * delta, -12.0 * delta, delta)
		if puffs[i].z > 0.7:
			puffs.remove_at(i)
	fx.queue_redraw()

func _draw_ride() -> void:
	if mode == 0:
		return
	var p: Vector2 = last
	var f: float = facing
	for q: Vector3 in puffs:
		fx.draw_circle(Vector2(q.x, q.y), 4.0 + q.z * 12.0, Color(0.85, 0.85, 0.85, 0.6 - q.z * 0.8))
	var hour: int = int(Time.get_time_dict_from_system()["hour"])
	if hour >= 19 or hour < 6:
		var beam: PackedVector2Array = PackedVector2Array([p + Vector2(28 * f, -6), p + Vector2(160 * f, -40), p + Vector2(160 * f, 34)])
		fx.draw_colored_polygon(beam, Color(1, 0.95, 0.6, 0.25))
	for i: int in 3:
		var y: float = -10.0 + i * 11.0
		fx.draw_line(p + Vector2(-42 * f, y), p + Vector2((-62 - i * 6) * f, y), Color(1, 1, 1, 0.45), 2.0)
	for x: float in [-22.0, 22.0]:
		var w: Vector2 = p + Vector2(x, 16)
		fx.draw_arc(w, 11.0, 0.0, TAU, 20, Color("151515"), 4.0)
		var spoke: Vector2 = Vector2.from_angle(spin * f) * 10.0
		fx.draw_line(w - spoke, w + spoke, Color("999999"), 2.0)
	if mode == 1:
		fx.draw_rect(Rect2(p + Vector2(-24, -2), Vector2(42, 15)), Color("1f9d8b"))
	else:
		fx.draw_polyline(PackedVector2Array([p + Vector2(-22, 16), p + Vector2(-6, -2), p + Vector2(8, 16), p + Vector2(-22, 16)]), Color("e0662f"), 4.0)
		fx.draw_line(p + Vector2(-6, -2), p + Vector2(17 * f, -4), Color("e0662f"), 4.0)
	fx.draw_line(p + Vector2(22 * f, 16), p + Vector2(17 * f, -12), Color("cccccc"), 4.0)
	fx.draw_circle(p + Vector2(28 * f, -6), 4.0, Color("fff2a0"))
