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
