extends CanvasLayer

const SAVE_PATH: String = "user://mizaan_plugins.json"
var root: Control
var modal: Control
var home_layer: int = 80

func setup_ui(order: int) -> void:
	home_layer = order
	layer = order
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _fit() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var s: float = minf(vp.x / 720.0, vp.y / 1280.0)
	scale = Vector2(s, s)
	root.size = vp / s

func _read_all() -> Dictionary:
	if FileAccess.file_exists(SAVE_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if parsed is Dictionary:
			return parsed
	return {}

func load_state(key: String, state: Dictionary) -> Dictionary:
	var saved: Variant = _read_all().get(key, {})
	if saved is Dictionary:
		state.merge(saved, true)
	return state

func save_state(key: String, state: Dictionary) -> void:
	var all: Dictionary = _read_all()
	all[key] = state
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all))

func today() -> String:
	return Time.get_date_string_from_system()

func plugin(plugin_name: String) -> Node:
	return get_node_or_null("/root/" + plugin_name)

func make_label(parent: Node, text: String, font_size: int = 26) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func make_button(parent: Node, text: String, action: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 66)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func open_modal(title: String) -> VBoxContainer:
	close_modal()
	layer = 100
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	make_label(box, title, 34)
	make_button(box, "Close", close_modal)
	modal = dim
	return box

func close_modal() -> void:
	if is_instance_valid(modal):
		root.remove_child(modal)
		modal.queue_free()
	modal = null
	layer = home_layer
