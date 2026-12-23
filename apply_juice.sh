#!/usr/bin/env bash
set -e
grep -q '^VoiceMission=' project.godot 2>/dev/null || { echo "Run from mizaan-city root after install_voice.sh"; exit 1; }

cat > scripts/plugins/VoiceOverlay.gd <<'GD'
extends CanvasLayer

signal mic_pressed
signal picture_pressed

const INK := Color("3b2a20")
const CREAM := Color("fff6e5")
const SHADOW := Color(0.23, 0.12, 0.05, 0.10)
const FILL := {"idle": Color("ff8a1f"), "speaking": Color("8d6e63"), "listening": Color("e53935"), "ok": Color("2eaf62"), "retry": Color("ffb300")}

const MIC_Y := 0.55
const EDGE := 1.7

var state := "idle"
var item := ""
var _art := Control.new()
var _card := StyleBoxFlat.new()
var _last := "idle"
var _pop := 1.0
var _shake := 0.0
var _r := 60.0
var _mic_pos := Vector2.ZERO
var _card_pos := Vector2.ZERO

func _ready() -> void:
layer = 100
_art.set_anchors_preset(Control.PRESET_FULL_RECT)
_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
_art.draw.connect(_paint)
add_child(_art)
_card.bg_color = CREAM
_card.set_corner_radius_all(30)
_card.set_border_width_all(5)
_card.border_color = Color("ffb74d")
_card.shadow_color = Color(0.23, 0.12, 0.05, 0.3)
_card.shadow_size = 14
_card.shadow_offset = Vector2(0, 8)

func _process(_delta: float) -> void:
var vp := _art.get_viewport_rect().size
_r = clampf(minf(vp.x, vp.y) * 0.085, 44.0, 90.0)
_mic_pos = Vector2(vp.x - _r * EDGE, vp.y * MIC_Y)
_card_pos = _mic_pos - Vector2(0, _r * 2.5)
if state != _last:
_last = state
create_tween().tween_property(self, "_pop", 1.0, 0.35).from(1.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
if state == "retry":
create_tween().tween_property(self, "_shake", 0.0, 0.5).from(1.0)
_art.queue_redraw()

func _input(event: InputEvent) -> void:
var touch := event is InputEventScreenTouch and event.pressed
var mouse := event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
if not (touch or mouse):
return
var out: Signal
if event.position.distance_to(_mic_pos) <= _r * 1.1:
out = mic_pressed
elif item != "" and event.position.distance_to(_card_pos) <= _r:
out = picture_pressed
else:
return
get_viewport().set_input_as_handled()
out.emit()

func _paint() -> void:
var t := Time.get_ticks_msec() / 1000.0
var unit := _r / 72.0
var shake := Vector2(sin(t * 40.0) * 14.0 * _shake, 0)
_art.draw_set_transform(_mic_pos + shake, 0.0, Vector2.ONE * unit * _pop)
_paint_mic(t)
if item != "":
var bob := Vector2(0, sin(t * 3.0) * 8.0 * unit)
_art.draw_set_transform(_card_pos + bob, sin(t * 1.5) * 0.04, Vector2.ONE * unit)
_paint_card(t)
_art.draw_set_transform(Vector2.ZERO)

func _paint_mic(t: float) -> void:
var col: Color = FILL.get(state, FILL["idle"])
for i in 4:
_art.draw_circle(Vector2(0, 10), 74 + i * 5, SHADOW)
if state == "listening":
for i in 3:
var p := fmod(t * 0.8 + i / 3.0, 1.0)
_art.draw_arc(Vector2.ZERO, 72 + p * 48, 0, TAU, 48, Color(col, 1.0 - p), 7, true)
_art.draw_circle(Vector2.ZERO, 74, CREAM)
_art.draw_circle(Vector2.ZERO, 66, col.darkened(0.2))
_art.draw_circle(Vector2(0, -4), 62, col)
if state == "ok":
_art.draw_polyline(PackedVector2Array([Vector2(-34, 0), Vector2(-9, 25), Vector2(37, -25)]), Color.WHITE, 15, true)
elif state == "retry":
_art.draw_arc(Vector2.ZERO, 30, -0.3, TAU - 1.3, 32, Color.WHITE, 11, true)
_art.draw_colored_polygon(PackedVector2Array([Vector2(2, -46), Vector2(34, -30), Vector2(3, -14)]), Color.WHITE)
elif state == "speaking":
_art.draw_colored_polygon(PackedVector2Array([Vector2(-36, -12), Vector2(-18, -12), Vector2(2, -32), Vector2(2, 32), Vector2(-18, 12), Vector2(-36, 12)]), Color.WHITE)
for i in 2:
var a := 0.4 + 0.6 * absf(sin(t * 5.0 - i))
_art.draw_arc(Vector2(4, 0), 16 + i * 16, -0.9, 0.9, 16, Color(1, 1, 1, a), 7, true)
else:
_art.draw_circle(Vector2(0, -26), 17, Color.WHITE)
_art.draw_rect(Rect2(-17, -26, 34, 28), Color.WHITE)
_art.draw_circle(Vector2(0, 2), 17, Color.WHITE)
_art.draw_arc(Vector2.ZERO, 30, 0, PI, 24, Color.WHITE, 8, true)
_art.draw_line(Vector2(0, 30), Vector2(0, 45), Color.WHITE, 8)

func _paint_card(t: float) -> void:
_art.draw_style_box(_card, Rect2(-64, -64, 128, 128))
if item == "water":
_art.draw_colored_polygon(PackedVector2Array([Vector2(-27, -10), Vector2(27, -10), Vector2(19, 42), Vector2(-19, 42)]), Color("29b6f6"))
_art.draw_polyline(PackedVector2Array([Vector2(-34, -42), Vector2(-21, 44), Vector2(21, 44), Vector2(34, -42)]), INK, 7, true)
_art.draw_line(Vector2(-19, -2), Vector2(-14, 30), Color(1, 1, 1, 0.8), 6)
elif item == "tea":
_art.draw_arc(Vector2(24, 14), 18, -PI / 2, PI / 2, 16, INK, 7, true)
_art.draw_rect(Rect2(-32, -8, 56, 46), Color("c8743c"))
_art.draw_rect(Rect2(-32, -8, 56, 46), INK, false, 5)
_art.draw_line(Vector2(-44, 45), Vector2(38, 45), INK, 7)
for i in 3:
var x := -20.0 + i * 16.0
var sway := sin(t * 4.0 + i) * 5.0
_art.draw_polyline(PackedVector2Array([Vector2(x, -18), Vector2(x + sway, -32), Vector2(x, -46)]), Color(INK, 0.45), 5, true)
GD

cat > scripts/plugins/MissionJuice.gd <<'GD'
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
GD

if ! grep -q '^MissionJuice=' project.godot; then
sed -i '/^VoiceMission=/a MissionJuice="*res://scripts/plugins/MissionJuice.gd"' project.godot
fi
echo "Juice installed."
