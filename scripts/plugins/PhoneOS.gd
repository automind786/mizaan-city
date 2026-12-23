extends "res://scripts/plugins/PluginBase.gd"

const WEATHERS: Array[String] = ["Sunny", "Breezy", "Light Rain"]
const QUOTES: Array[String] = [
	"Chhote qadam bhi manzil tak le jaate hain.",
	"Sabr aur mehnat, dono saath rakho.",
	"Aaj shukar ada karna mat bhoolna.",
	"Kal se behtar banna hi kaafi hai.",
]
var clock: Label

func _ready() -> void:
	setup_ui(95)
	var b: Button = make_button(root, "Phone", show_phone)
	b.custom_minimum_size = Vector2(100, 48)
	b.position = Vector2(12, 430)
	var timer: Timer = Timer.new()
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)

func _tick() -> void:
	if is_instance_valid(modal) and is_instance_valid(clock):
		clock.text = Time.get_datetime_string_from_system(false, true)

func show_phone() -> void:
	var box: VBoxContainer = open_modal("Mizaan OS")
	clock = make_label(box, "", 34)
	_tick()
	var bank: Node = plugin("MzBank")
	if bank != null:
		var d: Dictionary = bank.get("s")
		make_label(box, "Wallet: %d   |   Bank: %d" % [int(d["wallet"]), int(d["bank"])])
	var hud: Node = plugin("MzHUD")
	if hud != null:
		make_label(box, "Mausam: " + WEATHERS[int(hud.get("weather"))])
	make_label(box, QUOTES.pick_random(), 24)
