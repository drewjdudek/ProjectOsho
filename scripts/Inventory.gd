extends Node

signal food_changed(amount: int)

var food: int = 0

func add_food(amount: int) -> void:
	food += amount
	food_changed.emit(food)

func spend_food(amount: int) -> bool:
	if food < amount:
		return false
	food -= amount
	food_changed.emit(food)
	return true
