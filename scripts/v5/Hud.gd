extends CanvasLayer
const D = preload("res://scripts/v5/Data.gd")
var game: Node2D
var top: Label
var bar: ProgressBar
var mission: Label
var act: Button
var nap: Button
var modal: PanelContainer
var list: VBoxContainer
var minimap: Control
var armed: bool = false

func _ready() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var v: VBoxContainer = VBoxContainer.new()
	v.position = Vector2(16, 40)
	v.size.x = size.x - 32
	add_child(v)
	top = label(v, 28)
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 16
	bar.show_percentage = false
	v.add_child(bar)
	mission = label(v, 26)
	var row: HBoxContainer = HBoxContainer.new()
	v.add_child(row)
	button(row, "Stats", func() -> void: open("stats"))
	button(row, "Shop", func() -> void: open("shop"))
	button(row, "Sound", func() -> void:
		game.s["muted"] = not bool(game.s["muted"])
		game.sfx.muted = bool(game.s["muted"])
		D.save(game.s))
	button(row, "Reset", func() -> void: open("reset"))
	minimap = Control.new()
	minimap.position = Vector2(size.x - 160, 270)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_mini)
	add_child(minimap)
	var low: VBoxContainer = VBoxContainer.new()
	low.position = Vector2(40, size.y - 220)
	low.size.x = size.x - 80
	add_child(low)
	act = button(low, "Mission karo", func() -> void: game.do_mission())
	nap = button(low, "Aaram karo", func() -> void: game.rest())
	modal = PanelContainer.new()
	modal.position = Vector2(40, 260)
	modal.custom_minimum_size.x = size.x - 80
	modal.visible = false
	add_child(modal)
	list = VBoxContainer.new()
	modal.add_child(list)

func label(parent: Control, px: int) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func button(parent: Control, text: String, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 72
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func open(mode: String) -> void:
	for c: Node in list.get_children():
		list.remove_child(c)
		c.queue_free()
	var s: Dictionary = game.s
	if mode == "shop":
		var items: Dictionary = {"up_speed": "Tez chaal", "up_energy": "Bada energy cap", "up_xp": "XP multiplier"}
		for k: String in items.keys():
			var n: int = int(s[k])
			var price: String = "MAX" if n >= 5 else "%d coins" % (60 * (n + 1))
			button(list, "%s  Lv.%d  (%s)" % [items[k], n, price], func() -> void:
				game.buy(k)
				open("shop"))
	elif mode == "stats":
		label(list, 26).text = "Missions: %d\nBest coins: %d\nDay streak: %d\nMood: %d\n\nAchievements" % [s["total_missions_done"], s["best_coins"], s["day_streak"], s["mood"]]
		var goals: Array[Array] = [["First Mission", "total_missions_done", 1], ["Rich Saver", "best_coins", 500], ["Bookworm", "library_done", 3], ["Fitness Freak", "gym_done", 3]]
		for g: Array in goals:
			label(list, 24).text = "%s %s (%d/%d)" % ["[DONE]" if int(s[g[1]]) >= int(g[2]) else "[ ]", g[0], mini_of(int(s[g[1]]), int(g[2])), g[2]]
	else:
		label(list, 28).text = "Poora progress mit jayega. Pakka?"
		button(list, "Haan, reset karo", func() -> void:
			game.reset()
			modal.hide())
	button(list, "Band karo", func() -> void: modal.hide())
	modal.reset_size()
	modal.show()

func mini_of(a: int, b: int) -> int:
	return a if a < b else b

func refresh() -> void:
	var s: Dictionary = game.s
	var hr: int = int(game.game_minute / 60) % 24
	var ampm: String = "AM" if hr < 12 else "PM"
	var h12: int = hr % 12
	if h12 == 0: h12 = 12
	top.text = "Lv.%d  Coins %d  Energy %d/%d  |  Day %d %02d:%02d %s  (%s)" % [game.level(), s["coins"], s["energy"], game.max_energy(), game.game_day, h12, game.game_minute % 60, ampm, game.weather]
	bar.value = int(s["xp"]) % 100
	var goal: int = game.target()
	var row: Array = D.MISSIONS[int(s["mission"]) % D.MISSIONS.size()]
	mission.text = "%s: %s (%dm)" % [D.NAMES[goal], row[1], int(game.player.distance_to(D.POS[goal]) / 20.0)]
	var here: int = game.near()
	act.visible = here == goal and not modal.visible
	act.disabled = int(s["energy"]) < 15
	act.text = "Energy kam hai: PARK/CAFE jao" if act.disabled else "Mission karo"
	nap.visible = (here == 0 or here == 5) and not modal.visible
	minimap.queue_redraw()

func _draw_mini() -> void:
	minimap.draw_rect(Rect2(0, 0, 144, 214), Color(0, 0, 0, 0.55))
	for i: int in range(D.POS.size()):
		minimap.draw_circle(D.POS[i] / 15.0, 8 if i == game.target() else 5, D.COL[i])
	minimap.draw_circle(game.player / 15.0, 5, Color.WHITE)
	if game.joy_on:
		var from: Vector2 = game.joy_from - minimap.position
		minimap.draw_circle(from, 80, Color(1, 1, 1, 0.15))
		minimap.draw_circle(from + (game.joy_to - game.joy_from).limit_length(80), 34, Color(1, 1, 1, 0.5))
