extends Node

const GOLD := Color("ffc107")

var _target: Node
var _beacon: Node
var _fx := Control.new()
var _stars: Array = []
var _age := 9.0

func _ready() -> void:
process_mode = Node.PROCESS_MODE_ALWAYS
var layer := CanvasLayer.new()
layer.layer = 99
add_child(layer)
_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
_fx.draw.connect(_paint_burst)
layer.add_child(_fx)
_hook.call_deferred()

func _hook() -> void:
var mission := get_node_or_null("/root/VoiceMission")
if mission:
mission.mission_completed.connect(_on_done)

func show_beacon(target: Node) -> void:
hide_beacon()
if not (target is Node3D or target is Node2D):
return
var parent := target.get_parent()
if parent == null:
return
_target = target
_beacon = _make_3d() if target is Node3D else _make_2d()
parent.add_child.call_deferred(_beacon)

func hide_beacon() -> void:
if is_instance_valid(_beacon):
_beacon.queue_free()
_beacon = null

func _make_3d() -> Node3D:
var mat := StandardMaterial3D.new()
mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
mat.albedo_color = GOLD
var root := Node3D.new()
var ring := CylinderMesh.new()
ring.top_radius = 1.05
ring.bottom_radius = 1.05
ring.height = 0.08
var cone := CylinderMesh.new()
cone.top_radius = 0.35
cone.bottom_radius = 0.0
cone.height = 0.6
for mesh in [ring, cone]:
var m := MeshInstance3D.new()
m.mesh = mesh
m.material_override = mat
m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
root.add_child(m)
return root

func _make_2d() -> Node2D:
var n := Node2D.new()
n.z_index = 100
n.draw.connect(func():
var t := Time.get_ticks_msec() / 1000.0
var p := fmod(t, 1.0)
n.draw_arc(Vector2.ZERO, 28 + p * 24, 0, TAU, 40, Color(GOLD, 1.0 - p), 6, true)
n.draw_arc(Vector2.ZERO, 28, 0, TAU, 40, GOLD, 5, true)
var y := -80.0 + sin(t * 5.0) * 10.0
n.draw_colored_polygon(PackedVector2Array([Vector2(-20, y - 26), Vector2(20, y - 26), Vector2(0, y)]), GOLD))
return n

func _process(delta: float) -> void:
if is_instance_valid(_target) and is_instance_valid(_beacon) and _beacon.is_inside_tree():
var t := Time.get_ticks_msec() / 1000.0
_beacon.global_position = _target.global_position
if _beacon is Node3D:
var ring: Node3D = _beacon.get_child(0)
var arrow: Node3D = _beacon.get_child(1)
ring.position.y = 0.1
ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(t * 4.0))
arrow.position.y = 2.8 + 0.25 * sin(t * 5.0)
else:
_beacon.queue_redraw()
elif _beacon and not is_instance_valid(_target):
hide_beacon()
if _age < 1.3:
_age += delta
_fx.queue_redraw()

func _on_done(_item: String) -> void:
hide_beacon()
var center := _fx.get_viewport_rect().size * Vector2(0.5, 0.45)
_stars.clear()
for i in 24:
var vel := Vector2.from_angle(randf() * TAU) * randf_range(180, 520)
_stars.append({"pos": center, "vel": vel, "size": randf_range(10, 24), "color": [GOLD, Color("ff7043"), Color("66bb6a")].pick_random()})
_age = 0.0

func _paint_burst() -> void:
if _age >= 1.3:
return
var vp := _fx.get_viewport_rect().size
_fx.draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 0.92, 0.6, maxf(0.0, 0.35 - _age)))
var fade := clampf((1.3 - _age) * 2.0, 0.0, 1.0)
for s in _stars:
var pos: Vector2 = s.pos + s.vel * _age + Vector2(0, 450) * _age * _age
var pts := PackedVector2Array()
for i in 10:
var rad: float = s.size if i % 2 == 0 else s.size * 0.45
pts.append(pos + Vector2.from_angle(i * TAU / 10.0 + _age * 5.0) * rad)
_fx.draw_colored_polygon(pts, Color(s.color, fade))
