extends CharacterBody3D

const SPEED := 6.0
const GRAVITY := 9.8
const SELECT_RANGE := 15.0
const JOYPAD_DEVICE := 0

@export var camera_rig_path: NodePath = NodePath("../CameraRig")

var _camera: Camera3D
var _selected_townsfolk: Townsfolk
var _ground_target: Vector3

func _ready() -> void:
	var rig := get_node(camera_rig_path)
	rig.call("set_target", self)
	_camera = rig.get_node("Camera3D")

func _physics_process(delta: float) -> void:
	_handle_movement(delta)
	_update_pointer()
	_handle_orders()

func _handle_movement(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_joy_axis(JOYPAD_DEVICE, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(JOYPAD_DEVICE, JOY_AXIS_LEFT_Y)
	)

	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1.0
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_W):
		input_dir.y -= 1.0

	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()

	var move := Vector3.ZERO
	if _camera:
		var forward := -_camera.global_transform.basis.z
		var right := _camera.global_transform.basis.x
		forward.y = 0.0
		right.y = 0.0
		move = right.normalized() * input_dir.x + forward.normalized() * -input_dir.y
	else:
		move = Vector3(input_dir.x, 0.0, input_dir.y)

	velocity.x = move.x * SPEED
	velocity.z = move.z * SPEED
	if move.length() > 0.1:
		look_at(global_position + move, Vector3.UP)

	velocity.y -= GRAVITY * delta
	move_and_slide()

func _update_pointer() -> void:
	_ground_target = global_position
	var candidate: Townsfolk = null

	if _camera:
		var mouse_pos := get_viewport().get_mouse_position()
		var from := _camera.project_ray_origin(mouse_pos)
		var to := from + _camera.project_ray_normal(mouse_pos) * 200.0
		var query := PhysicsRayQueryParameters3D.create(from, to)
		var result := get_world_3d().direct_space_state.intersect_ray(query)

		if not result.is_empty():
			_ground_target = result.position
			var collider = result.get("collider")
			if collider is Townsfolk:
				candidate = collider as Townsfolk

	if candidate == null:
		candidate = _find_nearest_townsfolk()

	_set_selected(candidate)

func _find_nearest_townsfolk() -> Townsfolk:
	var nearest: Townsfolk = null
	var nearest_dist := SELECT_RANGE

	for node in get_tree().get_nodes_in_group("townsfolk"):
		var townsfolk := node as Townsfolk
		if townsfolk == null:
			continue
		var dist := global_position.distance_to(townsfolk.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = townsfolk

	return nearest

func _set_selected(candidate: Townsfolk) -> void:
	if candidate == _selected_townsfolk:
		return
	if _selected_townsfolk:
		_selected_townsfolk.set_selected(false)
	_selected_townsfolk = candidate
	if _selected_townsfolk:
		_selected_townsfolk.set_selected(true)

func _handle_orders() -> void:
	if _selected_townsfolk == null:
		return

	if Input.is_key_pressed(KEY_1) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_X):
		_selected_townsfolk.give_order(Townsfolk.Order.BUILD_CAMP, _ground_target)
	elif Input.is_key_pressed(KEY_2) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_Y):
		_selected_townsfolk.give_order(Townsfolk.Order.STEAL, _ground_target)
	elif Input.is_key_pressed(KEY_3) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_B):
		_selected_townsfolk.give_order(Townsfolk.Order.WORK_JOB, _ground_target)
