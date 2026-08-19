extends Node3D

const BUILDING_COUNT := 15
const POPULATION := 40
const HOMELESS_RATIO := 0.08
const GUARDED_RATIO := 0.8

const TOWNSFOLK_SCRIPT := preload("res://scripts/Townsfolk.gd")
const APPLE_SCRIPT := preload("res://scripts/Apple.gd")

const MALE_FIRST_NAMES := [
	"James", "Robert", "Michael", "David", "Daniel", "Carlos", "Miguel",
	"Anthony", "Kevin", "Marcus", "Tyrone", "Sam", "Eli", "Owen",
]
const FEMALE_FIRST_NAMES := [
	"Maria", "Linda", "Susan", "Jessica", "Sarah", "Karen", "Nancy",
	"Angela", "Denise", "Rosa", "Crystal", "Amber", "Tara", "Grace",
]
const LAST_NAMES := [
	"Garcia", "Johnson", "Smith", "Rivera", "Nguyen", "Brown", "Walker",
	"Reyes", "Coleman", "Foster", "Hayes", "Ramirez", "Ortiz", "Bell",
]

@export var player_path: NodePath = NodePath("../Player")

var _rng := RandomNumberGenerator.new()
var _building_positions: Array = []

func _ready() -> void:
	_rng.randomize()
	_spawn_campfire()
	_spawn_buildings()
	_spawn_dumpsters()
	_spawn_population()

func _spawn_campfire() -> void:
	var player := get_node(player_path) as Node3D
	var ground_top := 0.5
	var base_position := Vector3(player.global_position.x + 2, ground_top, player.global_position.z)

	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color8(255, 140, 40)
	fire_light.light_energy = 1.5
	fire_light.omni_range = 6.0
	fire_light.position = base_position + Vector3(0, 0.6, 0)
	add_child(fire_light)

	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.3
	mesh.bottom_radius = 0.5
	mesh.height = 0.4
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(80, 40, 20)
	mesh_instance.material_override = mat
	mesh_instance.position = base_position + Vector3(0, 0.2, 0)
	add_child(mesh_instance)

func _spawn_buildings() -> void:
	var per_row := 5
	var spacing := 9.0
	var jitter := 2.0
	var origin := Vector3(10, 0.5, -10)
	var row_count := int(ceil(float(BUILDING_COUNT) / per_row))

	_spawn_roads(origin, per_row, spacing, row_count)

	for i in range(BUILDING_COUNT):
		var row := i / per_row
		var col := i % per_row
		var jitter_offset := Vector3(_rng.randf_range(-jitter, jitter), 0, _rng.randf_range(-jitter, jitter))
		var pos := origin + Vector3(col * spacing, 0, row * spacing) + jitter_offset
		_building_positions.append(pos)

		var body := StaticBody3D.new()
		body.position = pos
		add_child(body)

		var width := _rng.randf_range(3.2, 5.0)
		var depth := _rng.randf_range(3.2, 5.0)
		var height := _rng.randf_range(2.5, 4.0)

		var mesh_instance := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(width, height, depth)
		mesh_instance.mesh = box
		mesh_instance.position = Vector3(0, height / 2.0, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color8(
			180 + _rng.randi_range(-20, 20),
			160 + _rng.randi_range(-20, 20),
			140
		)
		mesh_instance.material_override = mat
		body.add_child(mesh_instance)

		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = box.size
		shape.shape = box_shape
		shape.position = mesh_instance.position
		body.add_child(shape)

func _spawn_roads(origin: Vector3, per_row: int, spacing: float, row_count: int) -> void:
	var road_color := Color8(90, 85, 80)
	var row_span := (per_row - 1) * spacing + 6.0
	var col_span := (row_count - 1) * spacing + 6.0

	for row in range(row_count):
		var z := origin.z + row * spacing
		_spawn_road_strip(
			Vector3(origin.x + (per_row - 1) * spacing * 0.5, 0.51, z),
			Vector3(row_span, 0.02, 2.5),
			road_color
		)

	var main_road_x := origin.x - spacing * 0.5
	_spawn_road_strip(
		Vector3(main_road_x, 0.51, origin.z + (row_count - 1) * spacing * 0.5),
		Vector3(2.5, 0.02, col_span),
		road_color
	)

func _spawn_road_strip(pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh_instance.material_override = mat
	add_child(mesh_instance)

func _spawn_dumpsters() -> void:
	var positions := [Vector3(5, 0.5, 3), Vector3(3, 0.5, -4)]
	for pos in positions:
		_spawn_dumpster(pos)

func _spawn_dumpster(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	add_child(body)

	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.0, 1.4, 1.2)
	mesh_instance.mesh = box
	mesh_instance.position = Vector3(0, 0.7, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(60, 100, 60)
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = mesh_instance.position
	body.add_child(shape)

	for i in range(3):
		var angle := _rng.randf_range(0.0, TAU)
		var radius := _rng.randf_range(1.3, 1.9)
		var apple_pos := pos + Vector3(cos(angle) * radius, 0.15, sin(angle) * radius)
		_spawn_apple(apple_pos)

func _spawn_apple(pos: Vector3) -> void:
	var apple := Area3D.new()
	apple.set_script(APPLE_SCRIPT)
	apple.position = pos
	add_child(apple)

	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	mesh_instance.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(200, 30, 30)
	mesh_instance.material_override = mat
	apple.add_child(mesh_instance)

	var shape := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.18
	shape.shape = sphere_shape
	apple.add_child(shape)

func _spawn_population() -> void:
	var homeless_count := int(round(POPULATION * HOMELESS_RATIO))
	var housed_count := POPULATION - homeless_count
	var guarded_count := int(round(housed_count * GUARDED_RATIO))
	var moderate_count := housed_count - guarded_count

	var house_index := 0

	for i in range(homeless_count):
		_spawn_npc(Townsfolk.Category.HOMELESS, -1)

	for i in range(guarded_count):
		_spawn_npc(Townsfolk.Category.GUARDED, house_index % BUILDING_COUNT)
		house_index += 1

	for i in range(moderate_count):
		_spawn_npc(Townsfolk.Category.MODERATE, house_index % BUILDING_COUNT)
		house_index += 1

func _spawn_npc(category: int, house_id: int) -> void:
	var npc := CharacterBody3D.new()
	npc.set_script(TOWNSFOLK_SCRIPT)

	npc.category = category
	npc.house_id = house_id
	npc.age_bracket = _random_age(category)
	npc.relationship_status = _random_relationship(category)
	npc.gender = "Male" if _rng.randf() < 0.5 else "Female"
	npc.full_name = _random_name(npc.gender)

	match category:
		Townsfolk.Category.HOMELESS:
			npc.baseline_trust = _rng.randi_range(90, 100)
			npc.need_factor = _rng.randi_range(90, 100)
		Townsfolk.Category.GUARDED:
			npc.baseline_trust = _rng.randi_range(0, 25)
			npc.need_factor = _rng.randi_range(0, 25)
		Townsfolk.Category.MODERATE:
			npc.baseline_trust = _rng.randi_range(25, 55)
			npc.need_factor = _rng.randi_range(25, 55)

	npc.trust = npc.baseline_trust

	var spawn_pos: Vector3
	if house_id >= 0 and house_id < _building_positions.size():
		var base_pos: Vector3 = _building_positions[house_id]
		spawn_pos = base_pos + Vector3(_rng.randf_range(-2.5, 2.5), 1.0, _rng.randf_range(-2.5, 2.5))
	else:
		spawn_pos = Vector3(_rng.randf_range(-4, 8), 1.0, _rng.randf_range(2, 12))

	npc.position = spawn_pos
	add_child(npc)

func _random_name(gender: String) -> String:
	var first_names := MALE_FIRST_NAMES if gender == "Male" else FEMALE_FIRST_NAMES
	var first: String = first_names[_rng.randi_range(0, first_names.size() - 1)]
	var last: String = LAST_NAMES[_rng.randi_range(0, LAST_NAMES.size() - 1)]
	return "%s %s" % [first, last]

func _random_age(category: int) -> String:
	if category == Townsfolk.Category.HOMELESS:
		var ages := ["Child", "Teen", "Adult"]
		return ages[_rng.randi_range(0, ages.size() - 1)]
	var ages := ["Adult", "Adult", "Adult", "Elder"]
	return ages[_rng.randi_range(0, ages.size() - 1)]

func _random_relationship(category: int) -> String:
	if category == Townsfolk.Category.HOMELESS:
		return "Single"
	var statuses := ["Single", "Dating", "Married", "Divorced", "Widowed"]
	return statuses[_rng.randi_range(0, statuses.size() - 1)]
