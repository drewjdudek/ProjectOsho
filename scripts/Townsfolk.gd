class_name Townsfolk
extends CharacterBody3D

enum Order { NONE, BUILD_CAMP, STEAL, WORK_JOB }
enum ConversionState { NONE, CONVERTING, CONVERTED }
enum Category { HOMELESS, GUARDED, MODERATE }

const SPEED := 3.0
const WANDER_SPEED := 1.2
const GRAVITY := 9.8
const JOB_PAYOUT_INTERVAL := 4.0
const JOB_PAYOUT_AMOUNT := 5
const STEAL_PAYOUT_AMOUNT := 15
const STEAL_DURATION := 3.0
const BUILD_DURATION := 6.0
const CONVERSION_DAYS := 3
const TALK_TRUST_GAIN := 2
const GIVE_TRUST_GAIN := 8
const PREACH_TRUST_GAIN := 20
const PREACH_TRUST_LOSS := 15
const PREACH_FATIGUE_GAIN := 25.0
const PREACH_FATIGUE_DECAY := 5.0
const TRUST_RECOVERY_PER_DAY := 3
const LOCKOUT_SUSPICION := 15
const STEAL_WITNESS_BASE := 0.10
const STEAL_CAUGHT_CHANCE := 0.3
const STEAL_WITNESS_SUSPICION := 8
const BOB_AMPLITUDE := 0.05
const BOB_FREQUENCY := 14.0

const CLOTHING_COLORS := [
	Color8(120, 100, 80), Color8(90, 95, 100), Color8(150, 130, 90),
	Color8(100, 110, 90), Color8(140, 90, 80), Color8(95, 85, 110),
]
const CULT_ROBE_COLOR := Color8(235, 130, 30)

var category: int = Category.GUARDED
var house_id: int = -1
var age_bracket: String = "Adult"
var relationship_status: String = "Single"
var gender: String = "Female"
var full_name: String = "Stranger"

var trust: int = 0
var baseline_trust: int = 0
var need_factor: int = 0
var preach_fatigue: float = 0.0

var order: Order = Order.NONE
var order_target: Vector3

var conversion_state: ConversionState = ConversionState.NONE
var conversion_days_left: int = 0

var locked_out: bool = false
var jailed: bool = false
var is_possessed: bool = false
var is_interacting: bool = false

var sprite: Sprite3D
var icon_sprite: Sprite3D
var body_sprite: Sprite3D
var collision_shape: CollisionShape3D
var visual_root: Node3D

var _task_timer := 0.0
var _wander_timer := 0.0
var _wander_target: Vector3
var _clothing_color: Color
var _bob_phase := 0.0

func _ready() -> void:
	add_to_group("townsfolk")
	GameState.register_townsfolk(self)
	_wander_target = global_position
	_build_visuals()

func _build_visuals() -> void:
	collision_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	collision_shape.shape = capsule
	add_child(collision_shape)

	visual_root = Node3D.new()
	add_child(visual_root)

	_clothing_color = CLOTHING_COLORS[randi_range(0, CLOTHING_COLORS.size() - 1)]

	body_sprite = Sprite3D.new()
	body_sprite.pixel_size = 0.03
	body_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body_sprite.shaded = false
	body_sprite.position = Vector3(0, 0.3, 0)
	visual_root.add_child(body_sprite)

	sprite = Sprite3D.new()
	sprite.texture = SpriteGen.generate_face_texture(get_instance_id())
	sprite.pixel_size = 0.03
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.position = Vector3(0, 0.8, 0)
	visual_root.add_child(sprite)

	icon_sprite = Sprite3D.new()
	icon_sprite.pixel_size = 0.02
	icon_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon_sprite.shaded = false
	icon_sprite.position = Vector3(0, 1.45, 0)
	icon_sprite.visible = false
	visual_root.add_child(icon_sprite)

	_update_icon()
	_update_body_color()

func give_order(new_order: Order, target_position: Vector3) -> void:
	order = new_order
	order_target = target_position
	_task_timer = 0.0

func set_selected(selected: bool) -> void:
	if sprite == null:
		return
	sprite.modulate = Color(1.4, 1.3, 0.7) if selected else Color(1, 1, 1)

func trust_tier() -> String:
	if trust >= 90:
		return "Devoted"
	elif trust >= 70:
		return "Confidant"
	elif trust >= 45:
		return "Friend"
	elif trust >= 20:
		return "Acquaintance"
	return "Stranger"

func apply_talk() -> void:
	_gain_trust(TALK_TRUST_GAIN + int(need_factor * 0.05))

func apply_give_food() -> void:
	_gain_trust(GIVE_TRUST_GAIN + int(need_factor * 0.1))

func apply_preach() -> String:
	preach_fatigue = min(preach_fatigue + PREACH_FATIGUE_GAIN, 100.0)

	if trust >= preach_fatigue:
		_gain_trust(PREACH_TRUST_GAIN)
		return "receptive"

	trust = max(trust - PREACH_TRUST_LOSS, 0)
	if preach_fatigue >= 100.0:
		_lock_out()
		return "locked_out"
	return "rejected"

func invite_to_camp() -> bool:
	if trust < 90 or locked_out or jailed or conversion_state != ConversionState.NONE:
		return false
	conversion_state = ConversionState.CONVERTING
	conversion_days_left = CONVERSION_DAYS
	return true

func on_new_day() -> void:
	preach_fatigue = max(preach_fatigue - PREACH_FATIGUE_DECAY, 0.0)

	if trust < baseline_trust:
		trust = min(trust + TRUST_RECOVERY_PER_DAY, baseline_trust)

	if conversion_state == ConversionState.CONVERTING and GameState.suspicion < 70:
		conversion_days_left -= 1
		if conversion_days_left <= 0:
			conversion_state = ConversionState.CONVERTED
			_update_icon()
			_update_body_color()

func get_stats_dict() -> Dictionary:
	return {
		"name": full_name,
		"gender": gender,
		"category": Category.keys()[category],
		"age": age_bracket,
		"relationship_status": relationship_status,
		"trust": trust,
		"tier": trust_tier(),
		"need_factor": need_factor,
		"locked_out": locked_out,
		"jailed": jailed,
		"conversion_state": ConversionState.keys()[conversion_state],
		"conversion_days_left": conversion_days_left,
	}

func _gain_trust(amount: int) -> void:
	trust = clamp(trust + amount, 0, 100)

func _lock_out() -> void:
	locked_out = true
	GameState.add_suspicion(LOCKOUT_SUSPICION)
	_update_icon()

func _update_icon() -> void:
	if icon_sprite == null:
		return
	if locked_out:
		icon_sprite.texture = SpriteGen.generate_icon_texture("locked")
		icon_sprite.visible = true
	elif conversion_state == ConversionState.CONVERTED:
		icon_sprite.texture = SpriteGen.generate_icon_texture("cult")
		icon_sprite.visible = true
	else:
		icon_sprite.visible = false

func _update_body_color() -> void:
	if body_sprite == null:
		return
	var color := CULT_ROBE_COLOR if conversion_state == ConversionState.CONVERTED else _clothing_color
	body_sprite.texture = SpriteGen.generate_body_texture(color)

func _physics_process(delta: float) -> void:
	if jailed or is_possessed:
		return

	if is_interacting:
		_bob_phase = 0.0
		if visual_root:
			visual_root.position.y = 0.0
		return

	match order:
		Order.NONE:
			_wander(delta)
		Order.BUILD_CAMP, Order.STEAL, Order.WORK_JOB:
			_process_order(delta)

	velocity.y -= GRAVITY * delta
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if visual_root:
		if horizontal_speed > 0.1:
			_bob_phase += BOB_FREQUENCY * delta
			visual_root.position.y = sin(_bob_phase) * BOB_AMPLITUDE
		else:
			_bob_phase = 0.0
			visual_root.position.y = 0.0

func _wander(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(3.0, 7.0)
		_wander_target = global_position + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))

	var to_target := _wander_target - global_position
	to_target.y = 0.0

	if to_target.length() > 0.3:
		var direction := to_target.normalized()
		velocity.x = direction.x * WANDER_SPEED
		velocity.z = direction.z * WANDER_SPEED
		look_at(global_position + direction, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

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
		Order.STEAL:
			if _task_timer >= STEAL_DURATION:
				_resolve_steal()
		Order.WORK_JOB:
			if _task_timer >= JOB_PAYOUT_INTERVAL:
				_task_timer = 0.0
				GameState.add_gold(JOB_PAYOUT_AMOUNT)

func _resolve_steal() -> void:
	order = Order.NONE
	var witnessed := randf() < _steal_witness_chance()

	if witnessed:
		if randf() < STEAL_CAUGHT_CHANCE:
			_send_to_jail()
			return
		GameState.add_suspicion(STEAL_WITNESS_SUSPICION)

	GameState.add_gold(STEAL_PAYOUT_AMOUNT)

func _steal_witness_chance() -> float:
	var extra: float = max(GameState.suspicion - 40, 0) * 0.01
	return STEAL_WITNESS_BASE + extra

func _send_to_jail() -> void:
	jailed = true
	visible = false
	remove_from_group("townsfolk")
	if collision_shape:
		collision_shape.disabled = true
	set_physics_process(false)
