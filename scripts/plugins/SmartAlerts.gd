extends "res://scripts/plugins/PluginBase.gd"

const WEATHER_MSG: Array[String] = ["Mausam: dhoop nikal aayi", "Mausam: thandi hawa chal rahi hai", "Mausam: halki baarish shuru"]
var panel: PanelContainer
var label: Label
var tween: Tween
var last_weather: int = -1
var wait: float = 0.0

func _ready() -> void:
	setup_ui(101)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.18, 0.93)
	style.set_corner_radius_all(24)
	style.set_content_margin_all(16)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.modulate.a = 0.0
	root.add_child(panel)
	label = make_label(panel, "", 24)
	label.custom_minimum_size = Vector2(500, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func show_toast(msg: String) -> void:
	label.text = msg
	panel.reset_size()
	var x: float = (root.size.x - 532.0) * 0.5
	var y: float = root.size.y - 190.0
	panel.position = Vector2(x, y + 40.0)
	if tween != null:
		tween.kill()
	tween = create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)
	tween.parallel().tween_property(panel, "position:y", y, 0.2)
	tween.tween_interval(2.5)
	tween.tween_property(panel, "modulate:a", 0.0, 0.4)

func _process(delta: float) -> void:
	wait -= delta
	var hud: Node = plugin("MzHUD")
	if wait > 0.0 or hud == null:
		return
	wait = 1.0
	var w: int = int(hud.get("weather"))
	if last_weather >= 0 and w != last_weather:
		show_toast(WEATHER_MSG[w])
	last_weather = w
