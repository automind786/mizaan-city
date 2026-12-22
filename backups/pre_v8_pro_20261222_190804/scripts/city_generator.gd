extends Node3D
class_name CityGenerator

## Mizaan City - Procedural Low-Poly City Generator
## Godot 4.3 | Android ARM64 | Web
## Generates a collision-ready city without external assets.

signal zone_entered(zone_name: String)
signal zone_exited(zone_name: String)

@export_group("City Configuration")
@export_range(2, 10, 1) var grid_size: int = 4
@export_range(30.0, 150.0, 5.0) var block_size: float = 55.0
@export_range(8.0, 25.0, 1.0) var road_width: float = 14.0
@export var seed_value: int = 12345

@export_group("Building Configuration")
@export_range(2, 8, 1) var min_buildings_per_block: int = 3
@export_range(2, 10, 1) var max_buildings_per_block: int = 5
@export_range(8.0, 65.0, 1.0) var min_building_height: float = 12.0
@export_range(10.0, 100.0, 1.0) var max_building_height: float = 45.0

@export_group("Environment")
@export var generate_lane_markings: bool = true
@export var generate_windows: bool = true
@export var generate_zones: bool = true

const SIDEWALK_WIDTH: float = 2.0
const SIDEWALK_HEIGHT: float = 0.35
const GROUND_THICKNESS: float = 1.0

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var city_root: Node3D
var materials: Dictionary = {}
var city_width: float
var cell_size: float


func _ready() -> void:
	generate_city()


## Public generation function.
func generate_city() -> void:
	_clear_city()
	rng.seed = seed_value
	grid_size = clampi(grid_size, 2, 10)
	block_size = maxf(block_size, 30.0)
	road_width = maxf(road_width, 8.0)
	cell_size = block_size + road_width
	city_width = grid_size * block_size + (grid_size + 1) * road_width
	_create_materials()
	city_root = Node3D.new()
	city_root.name = "GeneratedCity"
	add_child(city_root)
	_create_ground()
	_create_roads()
	if generate_lane_markings:
		_create_lane_markings()
	for x in range(grid_size):
		for z in range(grid_size):
			_create_block(x, z)
	if generate_zones:
		_create_interactive_zones()


func _clear_city() -> void:
	var existing := get_node_or_null("GeneratedCity")
	if existing != null:
		remove_child(existing)
		existing.free()
	city_root = null


func _create_materials() -> void:
	materials.clear()
	materials["ground"] = _make_material(Color(0.31, 0.43, 0.30))
	materials["road"] = _make_material(Color(0.105, 0.12, 0.14))
	materials["lane"] = _make_material(Color(0.92, 0.88, 0.70))
	materials["sidewalk"] = _make_material(Color(0.56, 0.57, 0.55))
	materials["window_blue"] = _make_material(Color(0.20, 0.68, 0.88))
	materials["roof"] = _make_material(Color(0.22, 0.24, 0.27))
	materials["building_white"] = _make_material(Color(0.76, 0.75, 0.68))
	materials["building_blue"] = _make_material(Color(0.35, 0.51, 0.65))
	materials["building_sand"] = _make_material(Color(0.72, 0.55, 0.38))
	materials["building_gray"] = _make_material(Color(0.48, 0.51, 0.54))
	materials["building_green"] = _make_material(Color(0.40, 0.55, 0.43))
	materials["building_red"] = _make_material(Color(0.63, 0.35, 0.30))
	materials["zone_blue"] = _make_emission_material(Color(0.08, 0.42, 1.0))
	materials["zone_green"] = _make_emission_material(Color(0.10, 0.85, 0.30))
	materials["zone_yellow"] = _make_emission_material(Color(1.0, 0.65, 0.08))


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


func _make_emission_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.5
	material.roughness = 0.7
	return material


func _create_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "CityGround"
	city_root.add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(city_width, GROUND_THICKNESS, city_width)
	var visual := MeshInstance3D.new()
	visual.name = "GroundVisual"
	visual.mesh = mesh
	visual.material_override = materials["ground"]
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	body.position = Vector3(city_width * 0.5, -GROUND_THICKNESS * 0.5, city_width * 0.5)


func _create_roads() -> void:
	for i in range(grid_size + 1):
		var coordinate := road_width * 0.5 + i * cell_size
		_add_box(city_root, "VerticalRoad_%d" % i, Vector3(road_width, 0.08, city_width), Vector3(coordinate, 0.015, city_width * 0.5), materials["road"])
		_add_box(city_root, "HorizontalRoad_%d" % i, Vector3(city_width, 0.08, road_width), Vector3(city_width * 0.5, 0.015, coordinate), materials["road"])


func _create_lane_markings() -> void:
	var transforms: Array[Transform3D] = []
	var dash_length := 2.2
	var dash_spacing := 4.5
	var dash_width := 0.15
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(dash_width, 0.025, dash_length)
	var horizontal_basis := Basis(Vector3.UP, PI * 0.5)
	for i in range(grid_size + 1):
		var road_coordinate := road_width * 0.5 + i * cell_size
		var distance := dash_spacing
		while distance < city_width - dash_spacing:
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(road_coordinate, 0.075, distance)))
			transforms.append(Transform3D(horizontal_basis, Vector3(distance, 0.075, road_coordinate)))
			distance += dash_spacing
	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = dash_mesh
	multi_mesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi_mesh.set_instance_transform(i, transforms[i])
	var markings := MultiMeshInstance3D.new()
	markings.name = "RoadLaneMarkings"
	markings.multimesh = multi_mesh
	markings.material_override = materials["lane"]
	markings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city_root.add_child(markings)


func _create_block(block_x: int, block_z: int) -> void:
	var origin := Vector3(road_width + block_x * cell_size, 0.0, road_width + block_z * cell_size)
	var block_root := Node3D.new()
	block_root.name = "Block_%d_%d" % [block_x, block_z]
	block_root.position = origin
	city_root.add_child(block_root)
	_create_sidewalks(block_root)
	var building_count := rng.randi_range(min_buildings_per_block, max_buildings_per_block)
	var available_size := block_size - SIDEWALK_WIDTH * 2.0 - 5.0
	var columns := 2
	var rows := 2
	for i in range(building_count):
		var column := i % columns
		var row := int(i / columns)
		var cell_width := available_size / float(columns)
		var cell_depth := available_size / float(rows)
		var building_width := rng.randf_range(cell_width * 0.48, cell_width * 0.76)
		var building_depth := rng.randf_range(cell_depth * 0.48, cell_depth * 0.76)
		var local_x := SIDEWALK_WIDTH + 2.5 + (float(column) + 0.5) * cell_width
		var local_z := SIDEWALK_WIDTH + 2.5 + (float(row) + 0.5) * cell_depth
		var height := rng.randf_range(min_building_height, maxf(min_building_height, max_building_height))
		_create_building(block_root, i, Vector3(local_x, 0.0, local_z), Vector3(building_width, height, building_depth))


func _create_sidewalks(parent: Node3D) -> void:
	var width := block_size
	var thickness := SIDEWALK_HEIGHT
	var middle := width * 0.5
	_add_box(parent, "Sidewalk_North", Vector3(width, thickness, SIDEWALK_WIDTH), Vector3(middle, thickness * 0.5, SIDEWALK_WIDTH * 0.5), materials["sidewalk"])
	_add_box(parent, "Sidewalk_South", Vector3(width, thickness, SIDEWALK_WIDTH), Vector3(middle, thickness * 0.5, width - SIDEWALK_WIDTH * 0.5), materials["sidewalk"])
	_add_box(parent, "Sidewalk_West", Vector3(SIDEWALK_WIDTH, thickness, width), Vector3(SIDEWALK_WIDTH * 0.5, thickness * 0.5, middle), materials["sidewalk"])
	_add_box(parent, "Sidewalk_East", Vector3(SIDEWALK_WIDTH, thickness, width), Vector3(width - SIDEWALK_WIDTH * 0.5, thickness * 0.5, middle), materials["sidewalk"])


func _create_building(parent: Node3D, index: int, local_position: Vector3, size: Vector3) -> void:
	var building := StaticBody3D.new()
	building.name = "Building_%d" % index
	building.position = Vector3(local_position.x, size.y * 0.5 + SIDEWALK_HEIGHT, local_position.z)
	parent.add_child(building)
	var building_colors: Array[String] = ["building_white", "building_blue", "building_sand", "building_gray", "building_green", "building_red"]
	var selected_color: String = building_colors[rng.randi_range(0, building_colors.size() - 1)]
	var building_mesh := BoxMesh.new()
	building_mesh.size = size
	var visual := MeshInstance3D.new()
	visual.name = "BuildingVisual"
	visual.mesh = building_mesh
	visual.material_override = materials[selected_color]
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(visual)
	var collision := CollisionShape3D.new()
	collision.name = "BuildingCollision"
	var collision_shape := BoxShape3D.new()
	collision_shape.size = size
	collision.shape = collision_shape
	building.add_child(collision)
	var roof_height := 0.3
	_add_box(building, "RoofAccent", Vector3(size.x * 0.92, roof_height, size.z * 0.92), Vector3(0.0, size.y * 0.5 + roof_height * 0.5, 0.0), materials["roof"])
	if generate_windows:
		_create_building_windows(building, size)


func _create_building_windows(building: Node3D, size: Vector3) -> void:
	var window_mesh := BoxMesh.new()
	var window_width := minf(1.4, size.x * 0.12)
	var window_height := 1.8
	window_mesh.size = Vector3(window_width, window_height, 0.08)
	var transforms: Array[Transform3D] = []
	var horizontal_count := maxi(1, int(size.x / 3.5))
	var vertical_count := maxi(1, int(size.y / 4.0))
	var horizontal_spacing := size.x / float(horizontal_count + 1)
	var vertical_spacing := size.y / float(vertical_count + 1)
	for row in range(vertical_count):
		for column in range(horizontal_count):
			var window_x := -size.x * 0.5 + horizontal_spacing * float(column + 1)
			var window_y := -size.y * 0.5 + vertical_spacing * float(row + 1)
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(window_x, window_y, -size.z * 0.5 - 0.045)))
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(window_x, window_y, size.z * 0.5 + 0.045)))
	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = window_mesh
	multi_mesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi_mesh.set_instance_transform(i, transforms[i])
	var windows := MultiMeshInstance3D.new()
	windows.name = "BuildingWindows"
	windows.multimesh = multi_mesh
	windows.material_override = materials["window_blue"]
	windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(windows)


func _create_interactive_zones() -> void:
	var zones: Array[Dictionary] = [
		{"name": "Skill Academy", "color": "zone_blue", "block_x": 0, "block_z": 0, "size": Vector3(15.0, 0.3, 15.0)},
		{"name": "Market Hub", "color": "zone_green", "block_x": mini(1, grid_size - 1), "block_z": 0, "size": Vector3(17.0, 0.3, 17.0)},
		{"name": "Community Park", "color": "zone_yellow", "block_x": 0, "block_z": mini(1, grid_size - 1), "size": Vector3(19.0, 0.3, 19.0)}
	]
	for zone_data in zones:
		var block_x: int = zone_data["block_x"]
		var block_z: int = zone_data["block_z"]
		var block_origin := Vector3(road_width + block_x * cell_size, 0.0, road_width + block_z * cell_size)
		var zone_position := block_origin + Vector3(block_size * 0.5, SIDEWALK_HEIGHT + 0.15, block_size * 0.5)
		_create_zone(str(zone_data["name"]), zone_position, zone_data["size"], materials[zone_data["color"]])


func _create_zone(zone_name: String, position: Vector3, zone_size: Vector3, zone_material: StandardMaterial3D) -> void:
	var area := Area3D.new()
	area.name = zone_name.replace(" ", "") + "Zone"
	area.position = position
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	area.monitorable = true
	city_root.add_child(area)
	var marker_mesh := BoxMesh.new()
	marker_mesh.size = zone_size
	var marker := MeshInstance3D.new()
	marker.name = "ZoneMarker"
	marker.mesh = marker_mesh
	marker.material_override = zone_material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	area.add_child(marker)
	var trigger := CollisionShape3D.new()
	trigger.name = "ZoneTrigger"
	var trigger_shape := BoxShape3D.new()
	trigger_shape.size = Vector3(zone_size.x, 4.0, zone_size.z)
	trigger.shape = trigger_shape
	trigger.position.y = 2.0
	area.add_child(trigger)
	area.body_entered.connect(_on_zone_body_entered.bind(zone_name))
	area.body_exited.connect(_on_zone_body_exited.bind(zone_name))


func _on_zone_body_entered(body: Node3D, zone_name: String) -> void:
	if not body.is_in_group("player"):
		return
	zone_entered.emit(zone_name)


func _on_zone_body_exited(body: Node3D, zone_name: String) -> void:
	if not body.is_in_group("player"):
		return
	zone_exited.emit(zone_name)


func _add_box(parent: Node3D, object_name: String, box_size: Vector3, local_position: Vector3, material: StandardMaterial3D, with_collision: bool = false) -> Node3D:
	var container: Node3D
	if with_collision:
		container = StaticBody3D.new()
	else:
		container = Node3D.new()
	container.name = object_name
	container.position = local_position
	parent.add_child(container)
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_size
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	visual.mesh = box_mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	container.add_child(visual)
	if with_collision:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box_size
		collision.shape = shape
		container.add_child(collision)
	return container


func get_city_dimensions() -> Vector3:
	return Vector3(city_width, max_building_height, city_width)


func get_city_center() -> Vector3:
	return global_position + Vector3(city_width * 0.5, 0.0, city_width * 0.5)
