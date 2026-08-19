extends Node3D

const BOB_AMPLITUDE := 0.08
const BOB_FREQUENCY := 3.0

var _flame_mesh: MeshInstance3D
var _light: OmniLight3D
var _bob_time := 0.0
var _base_flame_y := 0.0

func _ready() -> void:
	add_to_group("campfire")
	_build_logs()
	_build_flame()
	_build_smoke()

func _build_logs() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(70, 45, 25)

	var rotations := [0.0, PI / 3.0, -PI / 3.0]
	for rot in rotations:
		var mesh_instance := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.09
		mesh.bottom_radius = 0.11
		mesh.height = 0.9
		mesh_instance.mesh = mesh
		mesh_instance.material_override = mat
		mesh_instance.position = Vector3(0, 0.15, 0)
		mesh_instance.rotation = Vector3(0, rot, PI / 2.0)
		add_child(mesh_instance)

func _build_flame() -> void:
	_flame_mesh = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.5
	_flame_mesh.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color8(255, 120, 30)
	mat.emission_enabled = true
	mat.emission = Color8(255, 140, 40)
	mat.emission_energy_multiplier = 2.0
	_flame_mesh.material_override = mat

	_base_flame_y = 0.45
	_flame_mesh.position = Vector3(0, _base_flame_y, 0)
	add_child(_flame_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color8(255, 140, 40)
	_light.light_energy = 1.5
	_light.omni_range = 6.0
	_light.position = Vector3(0, 0.6, 0)
	add_child(_light)

func _build_smoke() -> void:
	var smoke := CPUParticles3D.new()
	smoke.amount = 12
	smoke.lifetime = 3.0
	smoke.position = Vector3(0, 0.75, 0)
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 15.0
	smoke.gravity = Vector3(0, 0.3, 0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_min = 0.15
	smoke.scale_amount_max = 0.3
	smoke.color = Color(0.6, 0.6, 0.6, 0.35)

	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.3, 0.3)
	smoke.mesh = mesh

	add_child(smoke)

func _process(delta: float) -> void:
	_bob_time += delta * BOB_FREQUENCY

	if _flame_mesh:
		_flame_mesh.position.y = _base_flame_y + sin(_bob_time) * BOB_AMPLITUDE
		_flame_mesh.scale = Vector3.ONE * (1.0 + sin(_bob_time * 1.7) * 0.08)

	if _light:
		_light.light_energy = 1.4 + sin(_bob_time * 2.3) * 0.3
