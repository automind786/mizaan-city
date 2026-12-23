extends "res://scripts/plugins/PluginBase.gd"

const SHIFTS: Array[Dictionary] = [
	{"name": "Delivery", "secs": 30, "pay": 50},
	{"name": "Tuition", "secs": 60, "pay": 120},
	{"name": "Repair", "secs": 120, "pay": 260},
]
var s: Dictionary = {"wallet": 100, "bank": 0, "job": -1, "ends": 0.0, "day": "", "earned": 0, "claimed": false}
var status: Label
var was_ready: bool = false

func _ready() -> void:
	setup_ui(90)
	s = load_state("bank", s)
	var b: Button = make_button(root, "Bank", show_bank)
	b.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	b.position = Vector2(root.size.x - 122, root.size.y * 0.38)
	var t: Timer = Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)

func _new_day() -> void:
	if String(s["day"]) != today():
		s["day"] = today()
		s["earned"] = 0
		s["claimed"] = false

func _left() -> int:
	return maxi(0, ceili(float(s["ends"]) - Time.get_unix_time_from_system()))

func _status_text() -> String:
	var job: int = int(s["job"])
	if job < 0:
		return "Koi shift nahi chal rahi"
	if _left() > 0:
		return "%s: %ds baaki" % [SHIFTS[job]["name"], _left()]
	return "%s complete! Reward lo" % SHIFTS[job]["name"]

func _tick() -> void:
	if not is_instance_valid(modal) or not is_instance_valid(status):
		return
	status.text = _status_text()
	var ready_now: bool = int(s["job"]) >= 0 and _left() == 0
	if ready_now and not was_ready:
		show_bank()

func _commit() -> void:
	save_state("bank", s)
	var goals: Node = plugin("MzGoals")
	if goals != null:
		goals.call("check_balance", int(s["bank"]))

func spend(amount: int) -> bool:
	if int(s["wallet"]) < amount:
		return false
	s["wallet"] = int(s["wallet"]) - amount
	_commit()
	return true

func earn(amount: int) -> void:
	s["wallet"] = int(s["wallet"]) + amount
	_commit()

func _move(amount: int, deposit: bool) -> void:
	var from: String = "wallet" if deposit else "bank"
	var to: String = "bank" if deposit else "wallet"
	var n: int = mini(amount, int(s[from]))
	if n > 0:
		s[from] = int(s[from]) - n
		s[to] = int(s[to]) + n
		_commit()
		var goals: Node = plugin("MzGoals")
		if deposit and goals != null:
			goals.call("track", "deposit")
	show_bank()

func _start(job: int) -> void:
	s["job"] = job
	s["ends"] = Time.get_unix_time_from_system() + float(SHIFTS[job]["secs"])
	_commit()
	show_bank()

func _collect() -> void:
	var job: int = int(s["job"])
	if job < 0 or _left() > 0:
		return
	_new_day()
	var pay: int = int(SHIFTS[job]["pay"])
	s["job"] = -1
	s["earned"] = int(s["earned"]) + pay
	earn(pay)
	var goals: Node = plugin("MzGoals")
	if goals != null:
		goals.call("track", "shift")
	show_bank()

func _claim() -> void:
	_new_day()
	var bonus: int = roundi(int(s["earned"]) * 0.05)
	if not bool(s["claimed"]) and bonus > 0:
		s["claimed"] = true
		earn(bonus)
	show_bank()

func show_bank() -> void:
	_new_day()
	var box: VBoxContainer = open_modal("Mizaan Bank")
	make_label(box, "Wallet: %d   |   Bank: %d" % [int(s["wallet"]), int(s["bank"])])
	for deposit: bool in [true, false]:
		var row: HBoxContainer = HBoxContainer.new()
		box.add_child(row)
		var word: String = "Deposit" if deposit else "Withdraw"
		for amount: int in [50, 200]:
			make_button(row, "%s %d" % [word, amount], _move.bind(amount, deposit))
		make_button(row, "All", _move.bind(1000000000, deposit))
	var bonus: int = roundi(int(s["earned"]) * 0.05)
	var cb: Button = make_button(box, "Skill bonus 5%%: +%d" % bonus, _claim)
	cb.disabled = bool(s["claimed"]) or bonus <= 0
	make_label(box, "Din mein ek baar, aaj ki mehnat par. Deposit par koi interest nahi.", 20)
	status = make_label(box, _status_text())
	var job: int = int(s["job"])
	was_ready = job >= 0 and _left() == 0
	if was_ready:
		make_button(box, "Reward +%d" % int(SHIFTS[job]["pay"]), _collect)
	elif job < 0:
		for i: int in SHIFTS.size():
			make_button(box, "%s (%ds) +%d" % [SHIFTS[i]["name"], SHIFTS[i]["secs"], SHIFTS[i]["pay"]], _start.bind(i))
