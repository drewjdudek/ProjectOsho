class_name Townsfolk
extends CharacterBody3D

enum Order { NONE, BUILD_CAMP, STEAL, WORK_JOB }

const SPEED := 3.0
const GRAVITY := 9.8
const JOB_PAYOUT_INTERVAL := 4.0
const JOB_PAYOUT_AMOUNT := 5
const STEAL_PAYOUT_AMOUNT := 15
const STEAL_DURATION := 3.0
const BUILD_DURATION := 6.0

var order: Order = Order.NONE
var order_target: Vector3

var _task_timer: float = 0.0

@onready var mesh: MeshInstance3D = $MeshInstance3D

func _ready() -> void:
	add_to_group("townsfolk")

func give_order(new_order: Order, target_position: Vector3) -> void:
	order = new_order
	order_target = target_position
	_task_timer = 0.0

func set_selected(selected: bool) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.2) if selected else Color(0.7, 0.7, 0.75)
	mesh.material_override = material

func _physics_process(delta: float) -> void:
	match order:
		Order.NONE:
			velocity.x = 0.0
			velocity.z = 0.0
		Order.BUILD_CAMP, Order.STEAL, Order.WORK_JOB:
			_process_order(delta)

	velocity.y -= GRAVITY * delta
	move_and_slide()

func _process_order(delta: float) -> void:
	var to_target := order_target - global_position
	to_target.y = 0.0
	var distance := to_target.length()

	if distance > 0.5:
		var direction := to_target.normalized()
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		look_at(global_position + direction, Vector3.UP)
		_task_timer = 0.0
		return

	velocity.x = 0.0
	velocity.z = 0.0
	_task_timer += delta

	match order:
		Order.BUILD_CAMP:
			if _task_timer >= BUILD_DURATION:
				order = Order.NONE
				print("%s finished building the camp." % name)
		Order.STEAL:
			if _task_timer >= STEAL_DURATION:
				GameState.add_gold(STEAL_PAYOUT_AMOUNT)
				print("%s stole %d gold." % [name, STEAL_PAYOUT_AMOUNT])
				order = Order.NONE
		Order.WORK_JOB:
			if _task_timer >= JOB_PAYOUT_INTERVAL:
				_task_timer = 0.0
				GameState.add_gold(JOB_PAYOUT_AMOUNT)
				print("%s earned %d gold at work." % [name, JOB_PAYOUT_AMOUNT])
