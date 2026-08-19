extends CharacterBody3D

const SPEED := 6.0
const GRAVITY := 9.8
const SELECT_RANGE := 15.0
const INTERACT_RANGE := 2.2
const JOYPAD_DEVICE := 0
const BOB_AMPLITUDE := 0.05
const BOB_FREQUENCY := 14.0

@export var camera_rig_path: NodePath = NodePath("../CameraRig")
@export var ui_path: NodePath = NodePath("../UI")

var visual_root: Node3D

var _camera: Camera3D
var _ui: CanvasLayer
var _selected_townsfolk: Townsfolk
var _possessed: Townsfolk
var _ground_target: Vector3
var camp_position: Vector3

var _interact_pressed_last := false
var _unpossess_pressed_last := false
var _bob_phase := 0.0

func _ready() -> void:
	camp_position = global_position
	_build_visuals()

	var rig := get_node(camera_rig_path)
	rig.call("set_target", self)
	_camera = rig.get_node("Camera3D")

	_ui = get_node(ui_path)
	_ui.possess_requested.connect(_begin_possession)

func _build_visuals() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)

	visual_root = Node3D.new()
	add_child(visual_root)

	var body_sprite := Sprite3D.new()
	body_sprite.texture = SpriteGen.generate_body_texture(Color8(235, 130, 30))
	body_sprite.pixel_size = 0.035
	body_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body_sprite.shaded = false
	body_sprite.position = Vector3(0, 0.35, 0)
	visual_root.add_child(body_sprite)

	var sprite := Sprite3D.new()
	sprite.texture = SpriteGen.generate_player_icon_texture()
	sprite.pixel_size = 0.035
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.position = Vector3(0, 0.9, 0)
	visual_root.add_child(sprite)

func _physics_process(delta: float) -> void:
	var active_body: CharacterBody3D = _possessed if _possessed else self
	_move_body(active_body, delta)
	_update_pointer(active_body)
	_handle_input(active_body)

func _move_body(body: CharacterBody3D, delta: float) -> void:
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

	body.velocity.x = move.x * SPEED
	body.velocity.z = move.z * SPEED
	if move.length() > 0.1:
		body.look_at(body.global_position + move, Vector3.UP)

	body.velocity.y -= GRAVITY * delta
	body.move_and_slide()

	var horizontal_speed := Vector2(body.velocity.x, body.velocity.z).length()
	var body_visual_root: Node3D = body.get("visual_root")
	if body_visual_root:
		if horizontal_speed > 0.1:
			_bob_phase += BOB_FREQUENCY * delta
			body_visual_root.position.y = sin(_bob_phase) * BOB_AMPLITUDE
		else:
			_bob_phase = 0.0
			body_visual_root.position.y = 0.0

func _update_pointer(active_body: Node3D) -> void:
	_ground_target = active_body.global_position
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
		candidate = _find_nearest_townsfolk(active_body.global_position)

	_set_selected(candidate)

func _find_nearest_townsfolk(from_position: Vector3) -> Townsfolk:
	var nearest: Townsfolk = null
	var nearest_dist := SELECT_RANGE

	for node in get_tree().get_nodes_in_group("townsfolk"):
		var townsfolk := node as Townsfolk
		if townsfolk == null:
			continue
		var dist := from_position.distance_to(townsfolk.global_position)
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
		_ui.show_npc(_selected_townsfolk)
	else:
		_ui.hide_npc()

func _handle_input(active_body: Node3D) -> void:
	var interact_now := Input.is_key_pressed(KEY_F) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_X)
	if interact_now and not _interact_pressed_last:
		_on_interact_pressed(active_body)
	_interact_pressed_last = interact_now

	var unpossess_now := Input.is_key_pressed(KEY_TAB) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_START)
	if unpossess_now and not _unpossess_pressed_last:
		_end_possession()
	_unpossess_pressed_last = unpossess_now

func _on_interact_pressed(active_body: Node3D) -> void:
	if _ui.is_menu_open():
		_ui.close_menu()
		return

	if _selected_townsfolk and active_body.global_position.distance_to(_selected_townsfolk.global_position) <= INTERACT_RANGE:
		_ui.open_menu(_selected_townsfolk)
		return

	var campfire := get_tree().get_first_node_in_group("campfire") as Node3D
	if campfire and active_body.global_position.distance_to(campfire.global_position) <= INTERACT_RANGE:
		GameState.advance_day()
		_ui.show_message("You sleep by the fire... a new day begins.")

func _begin_possession(npc: Townsfolk) -> void:
	if _possessed or npc == null:
		return
	npc.is_possessed = true
	_possessed = npc
	visible = false
	var rig := get_node(camera_rig_path)
	rig.call("set_target", npc)

func _end_possession() -> void:
	if _possessed == null:
		return
	_possessed.is_possessed = false
	_possessed = null
	global_position = camp_position
	velocity = Vector3.ZERO
	visible = true
	var rig := get_node(camera_rig_path)
	rig.call("set_target", self)
