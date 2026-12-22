extends Node2D

const SaveManager := preload("res://scripts/SaveManager.gd")
const Missions := preload("res://scripts/Missions.gd")
const XP_PER_LEVEL := 100
const RANKS := ["Beginner", "Learner", "Builder", "Expert", "Master"]
const MAP_SIZE := Vector2(1440, 2560)
const PLACES := {
"PARK": {"rect": Rect2(120, 520, 480, 420), "color": Color("3f9b4f"), "solid": false},
"WORKSHOP": {"rect": Rect2(880, 640, 400, 300), "color": Color("c9772f"), "solid": true},
"BANK": {"rect": Rect2(160, 1640, 400, 300), "color": Color("3b6fb6"), "solid": true},
"MARKET": {"rect": Rect2(880, 1640, 400, 300), "color": Color("a3489a"), "solid": true},
}

var energy := 100
var coins := 0
var xp := 0
var mission := 0
var _inside := {}
var _level := 1
var _badge: Label
var _xp_bar: ProgressBar
var _reset_button: Button
var _reset_armed := false
var _reset_try := 0
var _spawn := Vector2.ZERO

var _buttons := {}
var _stats: Label
var _mission_label: Label
var _toast: Label
var _panel: PanelContainer
var _toast_tween: Tween
var _minimap: Control

@onready var player: CharacterBody2D = $Player

func _ready() -> void:
var window := get_window()
window.content_scale_size = Vector2i(720, 1280)
window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
RenderingServer.set_default_clear_color(Color("7fb069"))

_spawn = player.position
_load()
_level = _level_for(xp)
_build_world()
_build_decorations()
_build_hud()
player.setup_camera(MAP_SIZE)
get_viewport().size_changed.connect(_layout_hud)
_layout_hud()
_update_hud()

func _rect(rect: Rect2, color: Color) -> void:
var poly := Polygon2D.new()
poly.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
rect.end, Vector2(rect.position.x, rect.end.y)])
poly.color = color
add_child(poly)

func _circle(center: Vector2, radius: float, color: Color) -> void:
var pts := PackedVector2Array()
for i in 18:
pts.append(center + Vector2.from_angle(TAU * i / 18.0) * radius)
var poly := Polygon2D.new()
poly.polygon = pts
poly.color = color
add_child(poly)

func _label(text: String, size: int) -> Label:
var label := Label.new()
label.text = text
label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
label.add_theme_font_size_override("font_size", size)
label.add_theme_color_override("font_outline_color", Color.BLACK)
label.add_theme_constant_override("outline_size", 6)
return label

func _spawn_popup(text: String, color: Color, offset_y: float = -40.0) -> void:
var pop := _label(text, 32)
pop.modulate = color
pop.z_index = 30
pop.position = player.position + Vector2(-120, offset_y)
pop.size = Vector2(240, 44)
add_child(pop)
var tw := create_tween()
tw.set_parallel(true)
tw.tween_property(pop, "position:y", pop.position.y - 90.0, 1.1)
tw.tween_property(pop, "modulate:a", 0.0, 1.1)
tw.chain().tween_callback(pop.queue_free)

func _build_world() -> void:
_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("7fb069"))
_rect(Rect2(660, 0, 120, MAP_SIZE.y), Color("5d6168"))
_rect(Rect2(0, 1220, MAP_SIZE.x, 120), Color("5d6168"))

for place_name: String in PLACES:
var info: Dictionary = PLACES[place_name]
var rect: Rect2 = info["rect"]
var color: Color = info["color"]
_rect(rect.grow(10), color.darkened(0.38))
_rect(rect, color)

var title := _label(place_name, 46)
title.position = rect.position + Vector2(0, rect.size.y / 2.0 - 32)
title.size = Vector2(rect.size.x, 64)
title.z_index = 2
add_child(title)

if info["solid"]:
var body := StaticBody2D.new()
body.position = rect.get_center()
var shape := CollisionShape2D.new()
var box := RectangleShape2D.new()
box.size = rect.size
shape.shape = box
body.add_child(shape)
add_child(body)

var button := Button.new()
button.text = "INTERACT"
button.focus_mode = Control.FOCUS_NONE
button.add_theme_font_size_override("font_size", 30)
button.size = Vector2(220, 80)
button.position = Vector2(rect.get_center().x - 110, rect.position.y - 95)
button.z_index = 15
button.visible = false
button.pressed.connect(_interact.bind(place_name))
add_child(button)
_buttons[place_name] = button

func _build_decorations() -> void:
# Road dashed lane markings
for y in range(40, int(MAP_SIZE.y), 90):
if y > 1190 and y < 1370:
continue
_rect(Rect2(716, y, 8, 46), Color(1, 1, 1, 0.8))
for x in range(40, int(MAP_SIZE.x), 90):
if x > 630 and x < 810:
continue
_rect(Rect2(x, 1276, 46, 8), Color(1, 1, 1, 0.8))

# Crosswalks
for i in 4:
_rect(Rect2(674 + i * 26, 1185, 16, 30), Color(1, 1, 1, 0.88))
_rect(Rect2(674 + i * 26, 1345, 16, 30), Color(1, 1, 1, 0.88))
_rect(Rect2(625, 1234 + i * 26, 30, 16), Color(1, 1, 1, 0.88))
_rect(Rect2(785, 1234 + i * 26, 30, 16), Color(1, 1, 1, 0.88))

# Park fountain & trees
_circle(Vector2(360, 730), 62, Color("b8c2cc"))
_circle(Vector2(360, 730), 48, Color("4ea8de"))
_circle(Vector2(360, 730), 18, Color("a9def9"))
for tpos in [Vector2(180, 590), Vector2(540, 590), Vector2(180, 870), Vector2(540, 870)]:
_rect(Rect2(tpos + Vector2(-7, 6), Vector2(14, 24)), Color("6d4c41"))
_circle(tpos, 32, Color("2e7d32"))
_circle(tpos + Vector2(-6, -6), 20, Color("43a047"))

# Building roofs, doors, windows
for pname in ["WORKSHOP", "BANK", "MARKET"]:
var r: Rect2 = PLACES[pname]["rect"]
_rect(Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, 14)), Color(1, 1, 1, 0.22))
_rect(Rect2(r.get_center().x - 24, r.end.y - 54, 48, 54), Color("3e2723"))
for wx in [r.position.x + 42, r.end.x - 102]:
_rect(Rect2(wx, r.position.y + 48, 60, 44), Color("bbdefb"))
_rect(Rect2(wx + 28, r.position.y + 48, 4, 44), Color("546e7a"))

# Decorative trees along map borders
var edge_trees := [
Vector2(60, 260), Vector2(220, 180), Vector2(500, 210),
Vector2(960, 200), Vector2(1240, 240), Vector2(1370, 480),
Vector2(60, 1080), Vector2(1370, 1040),
Vector2(70, 1500), Vector2(1360, 1480),
Vector2(180, 2180), Vector2(460, 2280), Vector2(980, 2220), Vector2(1280, 2140),
]
for p in edge_trees:
_circle(p, 26, Color("388e3c"))
_circle(p + Vector2(-5, -5), 16, Color("66bb6a"))

func _build_hud() -> void:
var layer := CanvasLayer.new()
layer.layer = 10
add_child(layer)

_panel = PanelContainer.new()
_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
var style := StyleBoxFlat.new()
style.bg_color = Color(0.08, 0.1, 0.14, 0.88)
style.set_corner_radius_all(18)
style.set_content_margin_all(12)
_panel.add_theme_stylebox_override("panel", style)
layer.add_child(_panel)

var column := VBoxContainer.new()
column.mouse_filter = Control.MOUSE_FILTER_IGNORE
column.add_theme_constant_override("separation", 6)
_panel.add_child(column)

var row := HBoxContainer.new()
row.mouse_filter = Control.MOUSE_FILTER_IGNORE
column.add_child(row)

_badge = _label("", 22)
_badge.custom_minimum_size.x = 110
_badge.add_theme_color_override("font_color", Color("ffcc33"))
row.add_child(_badge)

_stats = _label("", 24)
_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
row.add_child(_stats)

_reset_button = Button.new()
_reset_button.text = "Reset"
_reset_button.focus_mode = Control.FOCUS_NONE
_reset_button.custom_minimum_size = Vector2(115, 56)
_reset_button.add_theme_font_size_override("font_size", 22)
_reset_button.pressed.connect(_on_reset_pressed)
row.add_child(_reset_button)

# XP Progress Bar
_xp_bar = ProgressBar.new()
_xp_bar.custom_minimum_size = Vector2(0, 12)
_xp_bar.max_value = XP_PER_LEVEL
_xp_bar.show_percentage = false
var bar_bg := StyleBoxFlat.new()
bar_bg.bg_color = Color(1, 1, 1, 0.15)
bar_bg.set_corner_radius_all(6)
var bar_fill := StyleBoxFlat.new()
bar_fill.bg_color = Color("ffcc33")
bar_fill.set_corner_radius_all(6)
_xp_bar.add_theme_stylebox_override("background", bar_bg)
_xp_bar.add_theme_stylebox_override("fill", bar_fill)
column.add_child(_xp_bar)

_mission_label = _label("", 24)
_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
_mission_label.add_theme_color_override("font_color", Color("ffd866"))
column.add_child(_mission_label)

# Live Mini-Map (top right below HUD)
_minimap = Control.new()
_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
_minimap.offset_left = -126
_minimap.offset_right = -14
_minimap.offset_top = 185
_minimap.offset_bottom = 385
_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
_minimap.draw.connect(_draw_minimap)
layer.add_child(_minimap)

_toast = _label("", 28)
_toast.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
_toast.offset_top = -240
_toast.offset_bottom = -90
_toast.offset_left = 30
_toast.offset_right = -30
_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
_toast.modulate.a = 0.0
layer.add_child(_toast)

func _draw_minimap() -> void:
var s := _minimap.size
_minimap.draw_rect(Rect2(Vector2.ZERO, s), Color(0.06, 0.08, 0.12, 0.8), true)
_minimap.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, 0.4), false, 2.0)

var sx := s.x / MAP_SIZE.x
var sy := s.y / MAP_SIZE.y

# Roads on minimap
_minimap.draw_rect(Rect2(660 * sx, 0, 120 * sx, s.y), Color(0.45, 0.48, 0.52, 0.8))
_minimap.draw_rect(Rect2(0, 1220 * sy, s.x, 120 * sy), Color(0.45, 0.48, 0.52, 0.8))

# Buildings
for pname: String in PLACES:
var r: Rect2 = PLACES[pname]["rect"]
var mr := Rect2(r.position.x * sx, r.position.y * sy, r.size.x * sx, r.size.y * sy)
_minimap.draw_rect(mr, PLACES[pname]["color"], true)

# Target mission pulse dot
if mission < Missions.LIST.size():
var tp: String = Missions.LIST[mission]["target_place"]
if PLACES.has(tp):
var c: Vector2 = PLACES[tp]["rect"].get_center()
var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
_minimap.draw_circle(Vector2(c.x * sx, c.y * sy), 6.0 + 3.0 * pulse, Color("ffcc33"))

# Player dot
_minimap.draw_circle(Vector2(player.position.x * sx, player.position.y * sy), 5.0, Color.WHITE)
_minimap.draw_circle(Vector2(player.position.x * sx, player.position.y * sy), 3.5, Color("e8593c"))

func _layout_hud() -> void:
var top := 12.0
if OS.has_feature("mobile"):
var safe := DisplayServer.get_display_safe_area()
var win_h := maxf(1.0, float(get_window().size.y))
top += safe.position.y * get_viewport_rect().size.y / win_h
_panel.offset_left = 12
_panel.offset_right = -12
_panel.offset_top = top

func _level_for(points: int) -> int:
return floori(points / float(XP_PER_LEVEL)) + 1

func _rank_name(level: int) -> String:
return RANKS[mini(level, RANKS.size()) - 1]

func _update_hud() -> void:
var level := _level_for(xp)
_badge.text = "Lv. %d\n%s" % [level, _rank_name(level)]
_stats.text = "Energy %d  |  Coins %d  |  XP %d" % [energy, coins, xp]
_xp_bar.value = xp % XP_PER_LEVEL
if mission < Missions.LIST.size():
_mission_label.text = "Mission (%d/%d): %s" % [mission + 1, Missions.LIST.size(), Missions.LIST[mission]["title"]]
else:
_mission_label.text = "Sab %d missions complete! Agla jald aayega." % Missions.LIST.size()

func _show_toast(text: String) -> void:
var level := _level_for(xp)
if level > _level:
text += "\nLevel Up! Ab aap Lv. %d ho! (%s)" % [level, _rank_name(level)]
_badge.modulate = Color(2, 2, 2)
create_tween().tween_property(_badge, "modulate", Color.WHITE, 1.2)
_spawn_popup("LEVEL UP! Lv.%d" % level, Color("ffcc33"), -90.0)
_level = level
_toast.text = text
_toast.modulate.a = 1.0
if _toast_tween:
_toast_tween.kill()
_toast_tween = create_tween()
_toast_tween.tween_interval(2.2)
_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)

func _load() -> void:
var data := SaveManager.load_game()
energy = mini(100, data["energy"])
coins = data["coins"]
xp = data["xp"]
mission = mini(data["mission"], Missions.LIST.size())

func _save() -> void:
SaveManager.save_game({"energy": energy, "coins": coins, "xp": xp, "mission": mission})

func _on_reset_pressed() -> void:
_reset_try += 1
if not _reset_armed:
_reset_armed = true
_reset_button.text = "Pakka?"
var this_try := _reset_try
await get_tree().create_timer(3.0).timeout
if this_try == _reset_try:
_disarm_reset()
return
_disarm_reset()
var data := SaveManager.DEFAULTS
energy = data["energy"]
coins = data["coins"]
xp = data["xp"]
mission = data["mission"]
_level = 1
player.position = _spawn
player.camera.reset_smoothing()
_save()
_update_hud()
_show_toast("Progress reset ho gaya.")

func _disarm_reset() -> void:
_reset_armed = false
_reset_button.text = "Reset"

func _mission_at(place_name: String) -> Dictionary:
if mission < Missions.LIST.size() and Missions.LIST[mission]["target_place"] == place_name:
return Missions.LIST[mission]
return {}

func _complete_mission() -> void:
var m: Dictionary = Missions.LIST[mission]
energy -= int(m["energy_cost"])
xp += int(m["reward_xp"])
coins += int(m["reward_coins"])
mission += 1
_save()
_update_hud()
_spawn_popup("+%d XP  +%d Coins" % [m["reward_xp"], m["reward_coins"]], Color("69f0ae"), -45.0)
_show_toast("%s: complete!  +%d XP  +%d Coins" % [m["title"], m["reward_xp"], m["reward_coins"]])

func _physics_process(_delta: float) -> void:
_minimap.queue_redraw()
var target := Rect2()
if mission < Missions.LIST.size():
var place: String = Missions.LIST[mission]["target_place"]
if PLACES.has(place):
target = PLACES[place]["rect"]
player.set_target(target)

for place_name: String in PLACES:
var info: Dictionary = PLACES[place_name]
var rect: Rect2 = info["rect"]
_buttons[place_name].visible = rect.grow(80).has_point(player.position)

var zone := rect.grow(80) if info["solid"] else rect
var inside := zone.has_point(player.position)
var entered: bool = inside and not _inside.get(place_name, false)
_inside[place_name] = inside
if entered:
var m := _mission_at(place_name)
if not m.is_empty() and int(m["energy_cost"]) == 0:
_complete_mission()

func _interact(place_name: String) -> void:
var m := _mission_at(place_name)
if not m.is_empty():
if energy >= int(m["energy_cost"]):
_complete_mission()
return
if place_name != "PARK":
_show_toast("Energy kam hai. Park mein aaram karo.")
return
match place_name:
"PARK":
energy = mini(100, energy + 10)
_spawn_popup("+10 Energy", Color("80d8ff"))
_show_toast("Park mein aaram kiya. Energy badhi.")
"WORKSHOP":
if energy < 10:
_show_toast("Energy kam hai. Park mein aaram karo.")
else:
energy -= 10
xp += 5
_spawn_popup("+5 XP", Color("ffd54f"))
_show_toast("Practice ki!  +5 XP")
"BANK":
_show_toast("Bank balance: %d Coins" % coins)
"MARKET":
if energy >= 100:
_show_toast("Energy already full hai.")
elif coins < 20:
_show_toast("Snack ke liye 20 Coins chahiye.")
else:
coins -= 20
energy = mini(100, energy + 25)
_spawn_popup("+25 Energy", Color("80d8ff"))
_show_toast("Snack khaya!  -20 Coins")
_update_hud()
_save()
