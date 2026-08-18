extends Node3D

const DISTANCE := 14.0
const HEIGHT_ANGLE_DEGREES := 35.264
const FOLLOW_SPEED := 6.0
const ROTATE_STEP_DEGREES := 90.0
const ROTATE_COOLDOWN := 0.35
const JOYPAD_DEVICE := 0

var _yaw_degrees := 45.0
var _target: Node3D
var _rotate_cooldown_timer := 0.0

@onready var camera: Camera3D = $Camera3D

func set_target(node: Node3D) -> void:
	_target = node
	if _target:
		global_position = _target.global_position + _offset()
		look_at(_target.global_position, Vector3.UP)

func _process(delta: float) -> void:
	if _target == null:
		return

	_rotate_cooldown_timer = max(_rotate_cooldown_timer - delta, 0.0)
	var rotate_left := Input.is_key_pressed(KEY_Q) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_LEFT_SHOULDER)
	var rotate_right := Input.is_key_pressed(KEY_E) or Input.is_joy_button_pressed(JOYPAD_DEVICE, JOY_BUTTON_RIGHT_SHOULDER)

	if _rotate_cooldown_timer <= 0.0:
		if rotate_left:
			_yaw_degrees -= ROTATE_STEP_DEGREES
			_rotate_cooldown_timer = ROTATE_COOLDOWN
		elif rotate_right:
			_yaw_degrees += ROTATE_STEP_DEGREES
			_rotate_cooldown_timer = ROTATE_COOLDOWN

	var desired_position := _target.global_position + _offset()
	global_position = global_position.lerp(desired_position, clamp(FOLLOW_SPEED * delta, 0.0, 1.0))
	look_at(_target.global_position, Vector3.UP)

func _offset() -> Vector3:
	var yaw_rad := deg_to_rad(_yaw_degrees)
	var pitch_rad := deg_to_rad(HEIGHT_ANGLE_DEGREES)
	return Vector3(
		sin(yaw_rad) * cos(pitch_rad),
		sin(pitch_rad),
		cos(yaw_rad) * cos(pitch_rad)
	) * DISTANCE
