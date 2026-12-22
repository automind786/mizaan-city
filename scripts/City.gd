extends Node2D

const MAP := Vector2(2000, 1400)
const BUILDINGS := [
    ["LIBRARY", Rect2(100, 100, 340, 240), Color(0.75, 0.45, 0.25)],
    ["MARKET", Rect2(540, 120, 300, 200), Color(0.85, 0.65, 0.2)],
    ["GHAR", Rect2(120, 430, 260, 140), Color(0.55, 0.4, 0.7)],
    ["SCHOOL", Rect2(100, 880, 380, 260), Color(0.25, 0.5, 0.8)],
    ["WORKSHOP", Rect2(560, 900, 280, 220), Color(0.5, 0.5, 0.55)],
    ["BANK", Rect2(1200, 880, 300, 240), Color(0.2, 0.6, 0.6)],
    ["CLINIC", Rect2(1600, 920, 300, 260), Color(0.8, 0.4, 0.45)],
]
const MISSIONS := [
    ["Park mein jao", Rect2(1180, 100, 720, 420)],
    ["Library ke darwaze par jao", Rect2(100, 340, 340, 80)],
    ["School ke darwaze par jao", Rect2(100, 800, 380, 80)],
]

var energy := 100.0
var coins := 0
var xp := 0
var mission := 0
var marker: Polygon2D

@onready var player: CharacterBody2D = $Player

func _ready() -> void:
    player.joystick = $HUD/Joystick
    for x in range(40, 2000, 100):
        if x < 880 or x > 1080:
            _add_rect(Rect2(x, 696, 50, 8), Color.WHITE)
    for y in range(40, 1400, 100):
        if y < 580 or y > 780:
            _add_rect(Rect2(996, y, 8, 50), Color.WHITE)
    for b in BUILDINGS:
        _add_solid(b[1], b[2], b[0])
    for wall in [Rect2(-50, 0, 50, MAP.y), Rect2(MAP.x, 0, 50, MAP.y), Rect2(0, -50, MAP.x, 50), Rect2(0, MAP.y, MAP.x, 50)]:
        _add_solid(wall, Color.BLACK, "")
    for pos in [Vector2(1260, 180), Vector2(1420, 440), Vector2(1700, 200), Vector2(1820, 430)]:
        _add_tree(pos)
    marker = _add_rect(Rect2(0, 0, 1, 1), Color(1, 0.9, 0.1, 0.35))
    _show_mission()

func _process(delta: float) -> void:
    var in_park: bool = MISSIONS[0][1].has_point(player.position)
    if in_park:
        energy += 10.0 * delta
    elif player.velocity.length() > 10.0:
        energy -= 2.0 * delta
    energy = clampf(energy, 0.0, 100.0)
    player.speed_factor = 1.0 if energy > 0.0 else 0.5

    if mission < MISSIONS.size() and MISSIONS[mission][1].has_point(player.position):
        coins += 50
        xp += 20
        mission += 1
        _show_mission()

    $HUD/Energy.text = "Energy: %d" % roundi(energy)
    $HUD/Stats.text = "Coins: %d   XP: %d" % [coins, xp]

func _show_mission() -> void:
    if mission >= MISSIONS.size():
        marker.hide()
        $HUD/Mission.text = "Shabaash! Saare missions poore."
        return
    var r: Rect2 = MISSIONS[mission][1]
    marker.polygon = _corners(r)
    $HUD/Mission.text = "Mission: " + MISSIONS[mission][0]

func _corners(r: Rect2) -> PackedVector2Array:
    return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

func _add_rect(r: Rect2, color: Color) -> Polygon2D:
    var p := Polygon2D.new()
    p.polygon = _corners(r)
    p.color = color
    add_child(p)
    return p

func _add_solid(r: Rect2, color: Color, title: String) -> void:
    _add_rect(r, color)
    var body := StaticBody2D.new()
    body.position = r.get_center()
    var col := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = r.size
    col.shape = shape
    body.add_child(col)
    add_child(body)
    var label := Label.new()
    label.text = title
    label.position = r.position
    label.size = r.size
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 32)
    add_child(label)

func _add_tree(pos: Vector2) -> void:
    var points := PackedVector2Array()
    for i in 10:
        points.append(pos + Vector2.from_angle(TAU * i / 10.0) * 45.0)
    var tree := Polygon2D.new()
    tree.polygon = points
    tree.color = Color(0.1, 0.4, 0.15)
    add_child(tree)
