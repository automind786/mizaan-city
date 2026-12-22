extends CanvasLayer
class_name MizaanV6Hud

var game: Node
var clock: Label
var weather: Label
var wallet: Label
var energy: ProgressBar
var hunger: ProgressBar
var mood: ProgressBar
var progress: ProgressBar
var status: Label
var modal: PanelContainer
var modal_title: Label
var modal_body: Label
var amount_input: LineEdit

func setup(owner: Node) -> void:
	game = owner
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	var head: HBoxContainer = HBoxContainer.new()
	box.add_child(head)
	clock = Label.new()
	clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(clock)
	weather = Label.new()
	head.add_child(weather)
	wallet = Label.new()
	box.add_child(wallet)
	energy = _bar(box, "Energy")
	hunger = _bar(box, "Hunger")
	mood = _bar(box, "Mood")
	var menu: HBoxContainer = HBoxContainer.new()
	box.add_child(menu)
	for item: String in ["Stats", "Shop", "Bank", "Sound", "Reset"]:
		var b: Button = Button.new()
		b.text = item
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_menu.bind(item.to_lower()))
		menu.add_child(b)
	var caption: Label = Label.new()
	caption.text = "CITY • Choose a place"
	box.add_child(caption)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for place: String in ["PARK", "CAFE", "MARKET", "GYM", "WORKSHOP", "TECH_HUB", "LIBRARY", "BANK"]:
		var b: Button = Button.new()
		b.text = place.replace("_", " ")
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(_visit.bind(place))
		grid.add_child(b)
	progress = ProgressBar.new()
	progress.max_value = 100.0
	progress.custom_minimum_size.y = 12
	box.add_child(progress)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)

	modal = PanelContainer.new()
	modal.visible = false
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.position = Vector2(-145, -130)
	modal.custom_minimum_size = Vector2(290, 260)
	add_child(modal)
	var inner: VBoxContainer = VBoxContainer.new()
	modal.add_child(inner)
	var title_row: HBoxContainer = HBoxContainer.new()
	inner.add_child(title_row)
	modal_title = Label.new()
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(modal_title)
	var close: Button = Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: modal.visible = false)
	title_row.add_child(close)
	modal_body = Label.new()
	modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(modal_body)
	amount_input = LineEdit.new()
	amount_input.placeholder_text = "Coins amount"
	amount_input.virtual_keyboard_type = LineEdit.VIRTUAL_KEYBOARD_TYPE_NUMBER
	inner.add_child(amount_input)
	var actions: HBoxContainer = HBoxContainer.new()
	inner.add_child(actions)
	var deposit_button: Button = Button.new()
	deposit_button.text = "Deposit"
	deposit_button.pressed.connect(_bank_action.bind(true))
	actions.add_child(deposit_button)
	var withdraw_button: Button = Button.new()
	withdraw_button.text = "Withdraw"
	withdraw_button.pressed.connect(_bank_action.bind(false))
	actions.add_child(withdraw_button)

func _bar(parent: VBoxContainer, name: String) -> ProgressBar:
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)
	var label: Label = Label.new()
	label.text = name
	label.custom_minimum_size.x = 65
	row.add_child(label)
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	return bar

func refresh(d: Dictionary, work_percent: float, text: String) -> void:
	var mins: int = int(d.get("minute", 510))
	var h: int = int(mins / 60) % 24
	var suffix: String = "AM" if h < 12 else "PM"
	var h12: int = h % 12
	if h12 == 0:
		h12 = 12
	clock.text = "Day %d • %02d:%02d %s" % [int(d.get("day", 1)), h12, mins % 60, suffix]
	weather.text = str(d.get("weather", "Sunny"))
	wallet.text = "Coins %d   Bank %d" % [int(d.get("coins", 0)), int(d.get("bank", 0))]
	energy.value = float(d.get("energy", 100.0))
	hunger.value = float(d.get("hunger", 100.0))
	mood.value = float(d.get("mood", 75.0))
	progress.value = work_percent
	status.text = text

func show_panel(title: String, body: String) -> void:
	modal_title.text = title
	modal_body.text = body
	amount_input.visible = title == "Bank"
	modal.visible = true

func _visit(place: String) -> void:
	game.call("visit_place", place)

func _menu(which: String) -> void:
	game.call("open_menu", which)

func _bank_action(is_deposit: bool) -> void:
	var amount: int = int(amount_input.text) if amount_input.text.is_valid_int() else 0
	if is_deposit:
		game.call("deposit", amount)
	else:
		game.call("withdraw", amount)
	modal_body.text = "Balance: %d coins" % int(game.get("data").get("bank", 0))
