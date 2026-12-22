extends Node2D

const CYCLE := 180.0  # ek poora din, seconds

var _tint: CanvasModulate
var _glows: Node2D
var _colors := Gradient.new()
var _time := 0.0

func _ready() -> void:
	_colors.offsets = PackedFloat32Array([0.0, 0.35, 0.5, 0.62, 0.85, 1.0])
	_colors.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color("ffb37a"),
		Color("6673b0"), Color("6673b0"), Color.WHITE])
	_tint = CanvasModulate.new()
	add_child(_tint)
	_glows = Node2D.new()
	_glows.z_index = 1
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glows.material = mat
	add_child(_glows)

func add_glow(points: PackedVector2Array, color: Color) -> void:
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = color
	poly.use_parent_material = true
	_glows.add_child(poly)

func _process(delta: float) -> void:
	_time = fmod(_time + delta, CYCLE)
	var color: Color = _colors.sample(_time / CYCLE)
	_tint.color = color
	_glows.modulate.a = clampf((1.0 - color.r) / 0.6, 0.0, 1.0)
