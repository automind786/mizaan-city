extends CanvasLayer
class_name MizaanV7Hud

var game: MizaanV7Game
var root: Control
var clock_label: Label
var weather_label: Label
var wallet_label: Label
var energy_bar: ProgressBar
var hunger_bar: ProgressBar
var mood_bar: ProgressBar
var health_bar: ProgressBar
var mission_label: Label
var status_label: Label
var modal: PanelContainer
var modal_title: Label
var modal_body: Label
var amount: LineEdit
var mini_map: Control
var near_label: Label

func setup(owner: Node) -> void:
	game=owner as MizaanV7Game
	root=Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_PASS
	add_child(root)
	var panel: PanelContainer=PanelContainer.new()
	panel.position=Vector2(8,8)
	panel.size=Vector2( get_viewport().get_visible_rect().size.x-16, 178)
	panel.modulate=Color(1,1,1,0.94)
	root.add_child(panel)
	var box: VBoxContainer=VBoxContainer.new()
	box.add_theme_constant_override("separation",2)
	panel.add_child(box)
	var top: HBoxContainer=HBoxContainer.new()
	box.add_child(top)
	clock_label=_label(top,"Day 1 • 08:30",16)
	clock_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	weather_label=_label(top,"Sunny",14)
	wallet_label=_label(box,"Coins 150 • Bank 0",14)
	energy_bar=_bar(box,"Energy",Color("55c98b"))
	hunger_bar=_bar(box,"Hunger",Color("e6b65c"))
	mood_bar=_bar(box,"Mood",Color("9a83e8"))
	health_bar=_bar(box,"Health",Color("e66d72"))
	var menu: HBoxContainer=HBoxContainer.new()
	box.add_child(menu)
	for item: String in ["Stats","Shop","Bank","Sound","Reset"]:
		var button: Button=Button.new()
		button.text=item
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y=31
		button.pressed.connect(_menu.bind(item.to_lower()))
		menu.add_child(button)
	mission_label=_label(root,"Mission: Park mein saans lo",15)
	mission_label.position=Vector2(12,194)
	mission_label.size=Vector2(get_viewport().get_visible_rect().size.x-24,42)
	mission_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	near_label=_label(root,"",13)
	near_label.position=Vector2(12,235)
	var grid_panel: PanelContainer=PanelContainer.new()
	var screen: Vector2=get_viewport().get_visible_rect().size
	grid_panel.position=Vector2(8,screen.y-164)
	grid_panel.size=Vector2(screen.x-16,112)
	root.add_child(grid_panel)
	var grid: GridContainer=GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",3)
	grid.add_theme_constant_override("v_separation",2)
	grid_panel.add_child(grid)
	for place: String in MizaanV7Data.PLACES:
		var button: Button=Button.new()
		button.text=place.replace("_"," ")
		button.custom_minimum_size=Vector2(0,31)
		button.add_theme_font_size_override("font_size",10)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose.bind(MizaanV7Data.PLACES.find(place)))
		grid.add_child(button)
	var action_row: HBoxContainer=HBoxContainer.new()
	action_row.position=Vector2(8,screen.y-47)
	action_row.size=Vector2(screen.x-16,40)
	root.add_child(action_row)
	var interact: Button=Button.new()
	interact.text="INTERACT"
	interact.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	interact.pressed.connect(func()->void: game.interact())
	action_row.add_child(interact)
	var mission: Button=Button.new()
	mission.text="MISSION COMPLETE"
	mission.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mission.pressed.connect(func()->void: game.complete_mission())
	action_row.add_child(mission)
	status_label=_label(root,"",13)
	status_label.position=Vector2(12,275)
	status_label.size=Vector2(screen.x-24,35)
	status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	mini_map=Control.new()
	mini_map.position=Vector2(screen.x-118,screen.y-300)
	mini_map.size=Vector2(108,108)
	mini_map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mini_map.draw.connect(_draw_minimap)
	root.add_child(mini_map)
	_create_modal()

func _label(parent: Node, value: String, font_size: int) -> Label:
	var label: Label=Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label

func _bar(parent: Node, title: String, tint: Color) -> ProgressBar:
	var row: HBoxContainer=HBoxContainer.new()
	parent.add_child(row)
	var label: Label=_label(row,title,11)
	label.custom_minimum_size.x=48
	var bar: ProgressBar=ProgressBar.new()
	bar.max_value=150.0 if title=="Energy" else 100.0
	bar.show_percentage=false
	bar.custom_minimum_size.y=8
	bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("fill",_fill_style(tint))
	row.add_child(bar)
	return bar

func _fill_style(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat=StyleBoxFlat.new()
	style.bg_color=color
	style.corner_radius_top_left=4
	style.corner_radius_top_right=4
	style.corner_radius_bottom_left=4
	style.corner_radius_bottom_right=4
	return style

func _create_modal() -> void:
	modal=PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.position=Vector2(-145,-160)
	modal.custom_minimum_size=Vector2(290,320)
	modal.visible=false
	root.add_child(modal)
	var box: VBoxContainer=VBoxContainer.new()
	modal.add_child(box)
	var row: HBoxContainer=HBoxContainer.new()
	box.add_child(row)
	modal_title=_label(row,"Details",18)
	modal_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var close: Button=Button.new()
	close.text="Close"
	close.pressed.connect(func()->void: _close())
	row.add_child(close)
	modal_body=_label(box,"",14)
	modal_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	amount=LineEdit.new()
	amount.placeholder_text="Coins amount"
	amount.virtual_keyboard_type=LineEdit.VIRTUAL_KEYBOARD_TYPE_NUMBER
	box.add_child(amount)
	var actions: HBoxContainer=HBoxContainer.new()
	box.add_child(actions)
	var deposit_button: Button=Button.new()
	deposit_button.text="Deposit"
	deposit_button.pressed.connect(func()->void: game.deposit(int(amount.text) if amount.text.is_valid_int() else 0); _show_bank())
	actions.add_child(deposit_button)
	var withdraw_button: Button=Button.new()
	withdraw_button.text="Withdraw"
	withdraw_button.pressed.connect(func()->void: game.withdraw(int(amount.text) if amount.text.is_valid_int() else 0); _show_bank())
	actions.add_child(withdraw_button)

func refresh(d: Dictionary, message: String, near_index: int) -> void:
	var minute: int=int(d.get("minute",510))
	var hour: int=int(minute/60)%24
	var suffix: String="AM" if hour<12 else "PM"
	var h12: int=hour%12
	if h12==0: h12=12
	clock_label.text="Day %d • %02d:%02d %s" % [int(d.get("day",1)),h12,minute%60,suffix]
	weather_label.text=str(d.get("weather","Sunny"))
	wallet_label.text="Coins %d • Bank %d" % [int(d.get("coins",0)),int(d.get("bank",0))]
	energy_bar.value=float(d.get("energy",100))
	hunger_bar.value=float(d.get("hunger",100))
	mood_bar.value=float(d.get("mood",75))
	health_bar.value=float(d.get("health",100))
	var mission: Array=MizaanV7Data.MISSIONS[posmod(int(d.get("mission",0)),MizaanV7Data.MISSIONS.size())]
	var target_index: int=int(mission[0])
	var distance_m: int=int(game.player.distance_to(MizaanV7Data.POSITIONS[target_index])/10.0)
	var rank_names: Array[String]=["Beginner","Learner","Builder","Expert","Master"]
	var rank_index: int=mini(4,maxi(0,int(int(game.data.get("xp",0))/500)))
	mission_label.text="Lv.%d %s • %dm\nMission: %s" % [1+int(game.data.get("xp",0))/100,rank_names[rank_index],distance_m,str(mission[1])]
	near_label.text="Near: "+MizaanV7Data.PLACES[near_index] if near_index>=0 else "Selected: "+MizaanV7Data.PLACES[game.selected_place]
	status_label.text=message
	mini_map.queue_redraw()

func _draw_minimap() -> void:
	var rect: Rect2=Rect2(Vector2.ZERO,mini_map.size)
	mini_map.draw_rect(rect,Color(0.07,0.10,0.13,0.88),true)
	for i: int in range(MizaanV7Data.POSITIONS.size()):
		var p: Vector2=MizaanV7Data.POSITIONS[i]/Vector2(3200,4400)*mini_map.size
		mini_map.draw_circle(p,3.2,MizaanV7Data.COLORS[i])
	var player_p: Vector2=game.player/Vector2(3200,4400)*mini_map.size
	mini_map.draw_circle(player_p,4.5,Color.WHITE)
	mini_map.draw_rect(rect,Color(1,1,1,0.5),false,1.0)

func _choose(index: int) -> void:
	game.choose_place(index)

func _menu(name: String) -> void:
	match name:
		"bank": _show_bank()
		"stats":
			_show("Stats","Level %d\nXP %d\nMissions complete %d\nFitness %d\nHealth %.0f%%" % [1+int(game.data["xp"])/100,int(game.data["xp"]),int(game.data["total_missions_done"]),int(game.data["fitness"]),float(game.data["health"])])
		"shop":
			_show("Shop","Coins: %d\nPermanent upgrades + outfit:" % int(game.data["coins"]))
			var upgrade_names: Dictionary={"up_speed":"Tez Chaal","up_energy":"Bada Energy Cap","up_xp":"XP Multiplier"}
			for key: String in ["up_speed","up_energy","up_xp"]:
				var level: int=int(game.data.get(key,0))
				var cost: int=60*(level+1)
				var upgrade_button: Button=Button.new()
				upgrade_button.text="%s Lv.%d • %s" % [upgrade_names[key],level,"MAX" if level>=5 else str(cost)+" coins"]
				upgrade_button.pressed.connect(func()->void: game.buy_upgrade(key); _menu("shop"))
				modal.get_child(0).add_child(upgrade_button)
			for i: int in range(5):
				var b: Button=Button.new()
				b.text=["Orange","Blue","Purple","Green","Gold"][i]
				b.pressed.connect(func()->void: game.set_outfit(i); _close())
				modal.get_child(0).add_child(b)
		"sound":
			game.toggle_sound()
		"reset":
			_show("Reset progress?","Reset se current v7 progress clear hoga. Existing v5 save file backup/migration source ke roop mein rahegi.")
			var reset_button: Button=Button.new()
			reset_button.text="Confirm Reset"
			reset_button.pressed.connect(func()->void: game.data=MizaanV7Data.defaults(); game.player=Vector2(1600,2100); game._save(); _close())
			modal.get_child(0).add_child(reset_button)

func _show_bank() -> void:
	_show("Bank","Wallet: %d\nBank: %d\nDaily skill bonus: +5%% of coins earned from activities (not bank balance)." % [int(game.data["coins"]),int(game.data["bank"])])
	amount.visible=true

func _show(title: String, body: String) -> void:
	game.modal_open=true
	modal_title.text=title
	modal_body.text=body
	amount.visible=false
	modal.visible=true

func _close() -> void:
	modal.visible=false
	game.modal_open=false
	for child: Node in modal.get_child(0).get_children():
		if child is Button and child.text not in ["Deposit","Withdraw","Close"]:
			child.queue_free()
