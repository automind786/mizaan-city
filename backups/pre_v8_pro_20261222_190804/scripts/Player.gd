extends CharacterBody2D

const SPEED := 330.0
const STICK_RADIUS := 90.0
const PX_PER_METER := 10.0
const GOLD := Color("ffcc33")

var _nav: Node2D
var _target := Rect2()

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

	_nav = Node2D.new()
	_nav.z_index = 20
	_nav.draw.connect(_draw_nav)
	add_child(_nav)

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

# Khali Rect2() = koi target nahi
func set_target(rect: Rect2) -> void:
	_target = rect

func _process(_delta: float) -> void:
	_nav.queue_redraw()

func _draw_nav() -> void:
	if not _target.has_area():
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
	var view_size := get_viewport_rect().size / camera.zoom
	var view := Rect2(camera.get_screen_center_position() - view_size / 2.0, view_size)
	view = view.grow_individual(0, -170, 0, 0)  # HUD wala hissa chhodo

	if view.has_point(_target.get_center()):
		# Target dikh raha hai: building highlight + upar marker
		var local := Rect2(_target.position - global_position, _target.size)
		_nav.draw_rect(local.grow(14), Color(GOLD, 0.4 + 0.6 * pulse), false, 8.0)
		var tip := Vector2(local.get_center().x, local.position.y - 108 - 14 * pulse)
		_nav.draw_colored_polygon(PackedVector2Array([
			tip, tip + Vector2(-24, -36), tip + Vector2(24, -36)]), GOLD)
		return

	var dir := global_position.direction_to(_target.get_center())
	var side := dir.orthogonal()
	var base := dir * (84.0 + 8.0 * pulse)
	var points := PackedVector2Array([
		base + dir * 34.0, base + side * 22.0, base + dir * 9.0, base - side * 22.0])
	_nav.draw_colored_polygon(points, GOLD)
	points.append(points[0])
	_nav.draw_polyline(points, Color("5c4300"), 3.0, true)

	var nearest := global_position.clamp(_target.position, _target.end)
	var text := "%dm" % roundi(global_position.distance_to(nearest) / PX_PER_METER)
	var font := ThemeDB.fallback_font
	var at := dir * 150.0 + Vector2(-60, 10)
	_nav.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, 8, Color.BLACK)
	_nav.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, GOLD)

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
