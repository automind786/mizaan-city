#!/usr/bin/env bash
# Project root (jahan project.godot hai) se chalao
set -e
[ -f project.godot ] || { echo "project.godot nahi mila. Pehle project folder mein cd karo."; exit 1; }
B="backup_$(date +%Y%m%d_%H%M%S)"; mkdir -p "$B" scripts scenes
for f in scripts/City.gd scripts/Player.gd scenes/City.tscn; do [ -f "$f" ] && cp "$f" "$B/"; done

cat << 'EOF' > scripts/City.gd
extends Node2D

const MAP_SIZE := Vector2(1440, 2560)
const PLACES := {
	"PARK": {"rect": Rect2(120, 520, 480, 420), "color": Color("3f9b4f"), "solid": false},
	"WORKSHOP": {"rect": Rect2(880, 640, 400, 300), "color": Color("c9772f"), "solid": true},
	"BANK": {"rect": Rect2(160, 1640, 400, 300), "color": Color("3b6fb6"), "solid": true},
	"MARKET": {"rect": Rect2(880, 1640, 400, 300), "color": Color("a3489a"), "solid": true},
}

var energy := 100
var coins := 0
var xp := 0
var mission := 0  # 0 = Park, 1 = Workshop, 2 = done

var _buttons := {}
var _stats: Label
var _mission_label: Label
var _toast: Label
var _panel: PanelContainer
var _toast_tween: Tween

@onready var player: CharacterBody2D = $Player

func _ready() -> void:
	var window := get_window()
	window.content_scale_size = Vector2i(720, 1280)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	RenderingServer.set_default_clear_color(Color("7fb069"))

	_build_world()
	_build_hud()
	player.setup_camera(MAP_SIZE)
	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()
	_update_hud()

func _rect(rect: Rect2, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)])
	poly.color = color
	add_child(poly)

func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label

func _build_world() -> void:
	_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("7fb069"))
	_rect(Rect2(660, 0, 120, MAP_SIZE.y), Color("6b6f76"))
	_rect(Rect2(0, 1220, MAP_SIZE.x, 120), Color("6b6f76"))

	for place_name: String in PLACES:
		var info: Dictionary = PLACES[place_name]
		var rect: Rect2 = info["rect"]
		var color: Color = info["color"]
		_rect(rect.grow(10), color.darkened(0.35))
		_rect(rect, color)

		var title := _label(place_name, 48)
		title.position = rect.position + Vector2(0, rect.size.y / 2.0 - 34)
		title.size = Vector2(rect.size.x, 68)
		add_child(title)

		if info["solid"]:
			var body := StaticBody2D.new()
			body.position = rect.get_center()
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = rect.size
			shape.shape = box
			body.add_child(shape)
			add_child(body)

		var button := Button.new()
		button.text = "INTERACT"
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 30)
		button.size = Vector2(220, 80)
		button.position = Vector2(rect.get_center().x - 110, rect.position.y - 95)
		button.z_index = 10
		button.visible = false
		button.pressed.connect(_interact.bind(place_name))
		add_child(button)
		_buttons[place_name] = button

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.85)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(_panel)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_stats = _label("", 28)
	column.add_child(_stats)
	_mission_label = _label("", 26)
	_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_label.add_theme_color_override("font_color", Color("ffd866"))
	column.add_child(_mission_label)

	_toast = _label("", 30)
	_toast.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -260
	_toast.offset_bottom = -100
	_toast.offset_left = 30
	_toast.offset_right = -30
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.modulate.a = 0.0
	layer.add_child(_toast)

# Notch / status bar ke neeche HUD
func _layout_hud() -> void:
	var top := 12.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var win_h := maxf(1.0, float(get_window().size.y))
		top += safe.position.y * get_viewport_rect().size.y / win_h
	_panel.offset_left = 12
	_panel.offset_right = -12
	_panel.offset_top = top

func _update_hud() -> void:
	_stats.text = "Energy %d   |   Coins %d   |   XP %d" % [energy, coins, xp]
	var texts := ["Mission: Park mein jao", "Mission: Workshop mein seekho",
		"Sab missions complete! Agla jald aayega."]
	_mission_label.text = texts[mission]

func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)

func _complete_mission(reward_xp: int, reward_coins: int) -> void:
	xp += reward_xp
	coins += reward_coins
	mission += 1
	_show_toast("Mission complete!  +%d XP  +%d Coins" % [reward_xp, reward_coins])
	_update_hud()

func _physics_process(_delta: float) -> void:
	for place_name: String in PLACES:
		var rect: Rect2 = PLACES[place_name]["rect"]
		_buttons[place_name].visible = rect.grow(80).has_point(player.position)

	var park: Rect2 = PLACES["PARK"]["rect"]
	if mission == 0 and park.has_point(player.position):
		_complete_mission(20, 50)

func _interact(place_name: String) -> void:
	match place_name:
		"PARK":
			energy = mini(100, energy + 10)
			_show_toast("Park mein aaram kiya. Energy badhi.")
		"WORKSHOP":
			if energy < 10:
				_show_toast("Energy kam hai. Park mein aaram karo.")
			else:
				energy -= 10
				if mission == 1:
					_complete_mission(30, 20)
				else:
					xp += 5
					_show_toast("Practice ki!  +5 XP")
		"BANK":
			_show_toast("Bank balance: %d Coins" % coins)
		"MARKET":
			if energy >= 100:
				_show_toast("Energy already full hai.")
			elif coins < 20:
				_show_toast("Snack ke liye 20 Coins chahiye.")
			else:
				coins -= 20
				energy = mini(100, energy + 25)
				_show_toast("Snack khaya!  -20 Coins")
	_update_hud()
EOF

cat << 'EOF' > scripts/Player.gd
extends CharacterBody2D

const SPEED := 330.0
const STICK_RADIUS := 90.0

var camera: Camera2D
var _map := Vector2(1440, 2560)
var _dragging := false
var _origin := Vector2.ZERO
var _current := Vector2.ZERO
var _stick: Control

func _ready() -> void:
	z_index = 5
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	shape.shape = circle
	add_child(shape)
	_add_circle(24.0, Color.WHITE, Vector2.ZERO)
	_add_circle(19.0, Color("e8593c"), Vector2.ZERO)
	_add_circle(8.0, Color("ffd9b3"), Vector2(0, -6))

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()

	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_stick = Control.new()
	_stick.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick.draw.connect(_draw_stick)
	layer.add_child(_stick)

func _add_circle(radius: float, color: Color, offset: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 24:
		points.append(offset + Vector2.from_angle(TAU * i / 24.0) * radius)
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = color
	add_child(poly)

func setup_camera(map_size: Vector2) -> void:
	_map = map_size
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(map_size.x)
	camera.limit_bottom = int(map_size.y)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	camera.reset_smoothing()

# Screen kabhi map se badi ho to zoom karke khali jagah hatao
func _fit_camera() -> void:
	var view := get_viewport_rect().size
	var z := maxf(1.0, maxf(view.x / _map.x, view.y / _map.y))
	camera.zoom = Vector2(z, z)

# Touch drag = joystick (touch se mouse events Godot khud banata hai)
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_origin = event.position
		_current = event.position
		_stick.queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		_current = event.position
		_stick.queue_redraw()

func _draw_stick() -> void:
	if not _dragging:
		return
	_stick.draw_circle(_origin, STICK_RADIUS, Color(1, 1, 1, 0.18))
	var knob := _origin + (_current - _origin).limit_length(STICK_RADIUS)
	_stick.draw_circle(knob, 36.0, Color(1, 1, 1, 0.55))

func _physics_process(_delta: float) -> void:
	if _dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dragging = false
		_stick.queue_redraw()

	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	dir.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	dir.y += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	if _dragging:
		var drag := _current - _origin
		if drag.length() > 12.0:
			dir = drag / STICK_RADIUS

	velocity = dir.limit_length(1.0) * SPEED
	move_and_slide()
	position = position.clamp(Vector2(24, 24), _map - Vector2(24, 24))
EOF

cat << 'EOF' > scenes/City.tscn
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/City.gd" id="1"]
[ext_resource type="Script" path="res://scripts/Player.gd" id="2"]

[node name="City" type="Node2D"]
script = ExtResource("1")

[node name="Player" type="CharacterBody2D" parent="."]
position = Vector2(720, 1280)
script = ExtResource("2")
EOF

echo "Update ho gaya. Purani files: $B"
