extends CanvasLayer

signal reset_confirmed
signal mute_pressed
signal stats_pressed
signal clicked

const MAP := Vector2(1440, 2560)

var _panel: PanelContainer
var _stats: Label
var _bar: ProgressBar
var _mission: Label
var _toast: Label
var _mute: Button
var _reset: Button
var _overlay: ColorRect
var _stats_text: Label
var _map: Control
var _places: Dictionary = {}
var _dot := Vector2.ZERO
var _target := Rect2()
var _reset_try := 0
var _armed := false
var _toast_tween: Tween

func _ready() -> void:
	layer = 10
	_panel = _box()
	_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_stats = _label(column, 24)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 12
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_bar)
	_mission = _label(column, 24)
	_mission.modulate = Color("ffd866")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_button(row, "Stats").pressed.connect(func() -> void: stats_pressed.emit())
	_mute = _button(row, "Sound: On")
	_mute.pressed.connect(func() -> void: mute_pressed.emit())
	_reset = _button(row, "Reset")
	_reset.pressed.connect(_on_reset)

	_map = Control.new()
	_map.size = Vector2(135, 240)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	add_child(_map)

	_toast = _label(self, 30)
	_toast.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -280
	_toast.offset_bottom = -100
	_toast.offset_left = 30
	_toast.offset_right = -30
	_toast.modulate.a = 0.0

	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.6)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var card: PanelContainer = _box()
	card.custom_minimum_size.x = 520
	center.add_child(card)
	var list := VBoxContainer.new()
	card.add_child(list)
	_stats_text = _label(list, 30)
	_button(list, "Close").pressed.connect(func() -> void: _overlay.visible = false)

func _box() -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.92)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(12)
	box.add_theme_stylebox_override("panel", style)
	return box

func _label(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	parent.add_child(label)
	return label

func _button(parent: Node, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(170, 60)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(func() -> void: clicked.emit())
	parent.add_child(button)
	return button

func _process(_delta: float) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var top := 12.0
	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		top += safe.position.y * view.y / maxf(1.0, get_window().size.y)
	_panel.offset_left = 12
	_panel.offset_right = -12
	_panel.offset_top = top
	_map.position = Vector2(view.x - 147.0, top + _panel.size.y + 10.0)

func refresh(data: Dictionary, level: int, rank: String, mission_text: String) -> void:
	_stats.text = "Lv. %d %s | Energy %d | Coins %d" % [level, rank, data["energy"], data["coins"]]
	var xp: int = data["xp"]
	_bar.value = xp % 100
	var mood: int = data["mood"]
	_mission.text = mission_text + ("  (Mood x%d)" % mood if mood > 0 else "")
	_mute.text = "Sound: Off" if data["muted"] == 1 else "Sound: On"

func toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.4)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)

func open_stats(data: Dictionary) -> void:
	_stats_text.text = "MY STATS\n\nDay streak: %d\nMissions done: %d\nBest coins: %d\nTotal XP: %d" % [
		data["day_streak"], data["total_missions_done"], data["best_coins"], data["xp"]]
	_overlay.visible = true

func set_map(places: Dictionary, dot: Vector2, target: Rect2) -> void:
	_places = places
	_dot = dot
	_target = target
	_map.queue_redraw()

func _draw_map() -> void:
	var s: float = _map.size.x / MAP.x
	_map.draw_rect(Rect2(Vector2.ZERO, _map.size), Color(0, 0, 0, 0.6))
	for key: String in _places:
		var rect: Rect2 = _places[key]["rect"]
		var color: Color = _places[key]["color"]
		_map.draw_rect(Rect2(rect.position * s, rect.size * s), color)
	if _target.has_area():
		_map.draw_rect(Rect2(_target.position * s, _target.size * s), Color("ffcc33"), false, 3.0)
	_map.draw_circle(_dot * s, 5.0, Color.WHITE)

# Pehla tap confirm maangta hai, 3 second ke andar doosra reset karta hai
func _on_reset() -> void:
	_reset_try += 1
	var this_try: int = _reset_try
	if _armed:
		_armed = false
		_reset.text = "Reset"
		reset_confirmed.emit()
		return
	_armed = true
	_reset.text = "Pakka?"
	await get_tree().create_timer(3.0).timeout
	if this_try == _reset_try:
		_armed = false
		_reset.text = "Reset"
