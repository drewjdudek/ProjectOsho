extends Label

func _ready() -> void:
	GameState.gold_changed.connect(_on_gold_changed)
	_on_gold_changed(GameState.gold)

func _on_gold_changed(amount: int) -> void:
	text = "Gold: %d" % amount
