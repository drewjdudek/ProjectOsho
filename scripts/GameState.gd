extends Node

signal gold_changed(amount: int)
signal suspicion_changed(amount: int)

const TOTAL_POPULATION := 40
const DAY_LENGTH_SECONDS := 30.0

var gold: int = 0
var suspicion: int = 0
var all_townsfolk: Array = []

var _day_timer := 0.0
var _game_over := false

func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)

func add_suspicion(amount: int) -> void:
	if _game_over:
		return
	suspicion = clamp(suspicion + amount, 0, 100)
	suspicion_changed.emit(suspicion)
	if suspicion >= 100:
		_trigger_game_over()

func register_townsfolk(npc: Node) -> void:
	all_townsfolk.append(npc)

func advance_day() -> void:
	if _game_over:
		return
	_day_timer = 0.0
	_on_new_day()

func recruitable_count() -> int:
	var count := 0
	for npc in all_townsfolk:
		if is_instance_valid(npc) and not npc.locked_out and not npc.jailed:
			count += 1
	return count

func _process(delta: float) -> void:
	if _game_over:
		return
	_day_timer += delta
	if _day_timer >= DAY_LENGTH_SECONDS:
		_day_timer = 0.0
		_on_new_day()

func _on_new_day() -> void:
	suspicion = max(suspicion - 1, 0)
	suspicion_changed.emit(suspicion)
	for npc in all_townsfolk:
		if is_instance_valid(npc):
			npc.on_new_day()

func _trigger_game_over() -> void:
	_game_over = true
	print("The cops have been called. Game over.")
