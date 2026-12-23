extends "res://scripts/plugins/PluginBase.gd"

const ITEMS: Dictionary = {
	"chai": {"name": "Chai & Snack", "cost": 25, "info": "+15 Mood"},
	"book": {"name": "Study Book", "cost": 80, "info": "+40 Knowledge XP"},
	"shoes": {"name": "Sports Shoes", "cost": 150, "info": "Walk habit par extra Mood"},
}
var s: Dictionary = {"owned": {}}

func _ready() -> void:
	setup_ui(98)
	s = load_state("market", s)
	var b: Button = make_button(root, "Shop+", show_market)
	b.custom_minimum_size = Vector2(100, 48)
	b.position = Vector2(12, 592)

func owns(id: String) -> bool:
	var owned: Dictionary = s["owned"]
	return int(owned.get(id, 0)) > 0

func _buy(id: String) -> void:
	var bank: Node = plugin("MzBank")
	var msg: String = "Coins kam hain"
	if bank != null and bool(bank.call("spend", int(ITEMS[id]["cost"]))):
		var owned: Dictionary = s["owned"]
		owned[id] = int(owned.get(id, 0)) + 1
		save_state("market", s)
		msg = String(ITEMS[id]["name"]) + " khareed liya!"
		var hud: Node = plugin("MzHUD")
		if id == "chai" and hud != null:
			hud.call("add_mood", 15.0)
		var quests: Node = plugin("MzQuests")
		if id == "book" and quests != null:
			var career: Dictionary = quests.get("s")
			var xp: Dictionary = career["xp"]
			xp["Knowledge"] = int(xp.get("Knowledge", 0)) + 40
			quests.call("save_state", "career", career)
	var toast: Node = plugin("MzToast")
	if toast != null:
		toast.call("show_toast", msg)
	show_market()

func show_market() -> void:
	var box: VBoxContainer = open_modal("Life Market & Inventory")
	var bank: Node = plugin("MzBank")
	if bank != null:
		var d: Dictionary = bank.get("s")
		make_label(box, "Wallet: %d" % int(d["wallet"]))
	var owned: Dictionary = s["owned"]
	for id: String in ITEMS:
		var item: Dictionary = ITEMS[id]
		make_label(box, "%s (%s)  |  Aapke paas: %d" % [item["name"], item["info"], int(owned.get(id, 0))], 22)
		var b: Button = make_button(box, "Kharido: %d coins" % int(item["cost"]), _buy.bind(id))
		if id == "shoes" and owns(id):
			b.text = "Badge mil gaya: Fit Walker"
			b.disabled = true


# Optional voice order. Manual buying is unchanged.
func voice_order(drink: String = "tea") -> void:
	VoiceMission.start(drink)
