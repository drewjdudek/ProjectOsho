extends CanvasLayer

signal possess_requested(npc: Townsfolk)

var _stats_npc: Townsfolk
var _menu_npc: Townsfolk

var _stats_panel: PanelContainer
var _stats_label: Label
var _menu_panel: PanelContainer
var _menu_vbox: VBoxContainer
var _hud_label: Label
var _toast_label: Label
var _toast_timer := 0.0

func _ready() -> void:
	_build_hud()
	_build_stats_panel()
	_build_action_menu()
	Inventory.food_changed.connect(_on_counters_changed)
	GameState.gold_changed.connect(_on_counters_changed)
	GameState.suspicion_changed.connect(_on_counters_changed)
	_refresh_hud()

func _process(delta: float) -> void:
	if _stats_panel.visible:
		_refresh_stats()

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false

func _build_hud() -> void:
	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 20)
	_hud_label.position = Vector2(16, 16)
	add_child(_hud_label)

	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 24)
	_toast_label.position = Vector2(420, 640)
	_toast_label.visible = false
	add_child(_toast_label)

func show_message(text: String) -> void:
	_toast_label.text = text
	_toast_label.visible = true
	_toast_timer = 2.5

func _build_stats_panel() -> void:
	_stats_panel = PanelContainer.new()
	_stats_panel.visible = false
	_stats_panel.position = Vector2(980, 60)
	_stats_panel.custom_minimum_size = Vector2(284, 260)
	add_child(_stats_panel)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 16)
	_stats_panel.add_child(_stats_label)

func _build_action_menu() -> void:
	_menu_panel = PanelContainer.new()
	_menu_panel.visible = false
	_menu_panel.position = Vector2(520, 220)
	_menu_panel.custom_minimum_size = Vector2(240, 260)
	add_child(_menu_panel)

	_menu_vbox = VBoxContainer.new()
	_menu_panel.add_child(_menu_vbox)

func show_npc(npc: Townsfolk) -> void:
	_stats_npc = npc
	_stats_panel.visible = true
	_refresh_stats()

func hide_npc() -> void:
	_stats_npc = null
	_stats_panel.visible = false

func is_menu_open() -> bool:
	return _menu_panel.visible

func _refresh_stats() -> void:
	if _stats_npc == null:
		return
	var s := _stats_npc.get_stats_dict()
	var text := ""
	text += "%s (%s)\n" % [s.name, s.gender]
	text += "Trust: %d (%s)\n" % [s.trust, s.tier]
	text += "Need: %d\n" % s.need_factor
	text += "Age: %s\n" % s.age
	text += "Relationship: %s\n" % s.relationship_status
	text += "Category: %s\n" % s.category

	if s.jailed:
		text += "\nIN JAIL\n"
	elif s.locked_out:
		text += "\nLOCKED OUT\n"
	elif s.conversion_state == "CONVERTING":
		text += "\nConverting... %d days left\n" % s.conversion_days_left
	elif s.conversion_state == "CONVERTED":
		text += "\nCONVERTED (cult member)\n"

	_stats_label.text = text

func open_menu(npc: Townsfolk) -> void:
	if npc.jailed:
		return

	_menu_npc = npc
	npc.is_interacting = true

	for child in _menu_vbox.get_children():
		child.queue_free()

	if npc.locked_out:
		_add_menu_label("They won't talk to you anymore.")
		_menu_panel.visible = true
		return

	if npc.conversion_state == Townsfolk.ConversionState.CONVERTED:
		_add_menu_button("Build Camp", func(): _issue_order(Townsfolk.Order.BUILD_CAMP))
		_add_menu_button("Steal", func(): _issue_order(Townsfolk.Order.STEAL))
		_add_menu_button("Work Job", func(): _issue_order(Townsfolk.Order.WORK_JOB))
		_add_menu_button("Possess", func(): _request_possess())
	elif npc.conversion_state == Townsfolk.ConversionState.CONVERTING:
		_add_menu_label("Converting... %d days left" % npc.conversion_days_left)
	else:
		_add_menu_button("Talk Normal", func(): _apply_action("talk"))
		if Inventory.food > 0:
			_add_menu_button("Give Food (%d)" % Inventory.food, func(): _apply_action("give"))
		_add_menu_button("Preach", func(): _apply_action("preach"))
		_add_menu_button("Invite to Camp", func(): _apply_action("invite"))

	_menu_panel.visible = true

func close_menu() -> void:
	_menu_panel.visible = false
	if _menu_npc:
		_menu_npc.is_interacting = false
	_menu_npc = null

func _add_menu_button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	_menu_vbox.add_child(button)

func _add_menu_label(text: String) -> void:
	var label := Label.new()
	label.text = text
	_menu_vbox.add_child(label)

func _apply_action(action: String) -> void:
	if _menu_npc == null:
		return

	match action:
		"talk":
			_menu_npc.apply_talk()
		"give":
			if Inventory.spend_food(1):
				_menu_npc.apply_give_food()
		"preach":
			_menu_npc.apply_preach()
		"invite":
			_menu_npc.invite_to_camp()

	close_menu()
	_refresh_stats()

func _issue_order(order: int) -> void:
	if _menu_npc:
		_menu_npc.give_order(order, _menu_npc.global_position)
	close_menu()

func _request_possess() -> void:
	if _menu_npc:
		possess_requested.emit(_menu_npc)
	close_menu()

func _on_counters_changed(_amount: int) -> void:
	_refresh_hud()

func _refresh_hud() -> void:
	_hud_label.text = "Gold: %d   Food: %d   Suspicion: %d   Recruitable: %d/%d" % [
		GameState.gold, Inventory.food, GameState.suspicion,
		GameState.recruitable_count(), GameState.TOTAL_POPULATION
	]
