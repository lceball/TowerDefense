class_name Economy
extends RefCounted
## Holds the player's resources and lives and announces every change through signals.

signal resources_changed(resources: int)
signal lives_changed(lives: int)
signal depleted()

var resources: int = 0
var lives: int = 0


func _init(starting_resources: int = 150, starting_lives: int = 20) -> void:
	resources = starting_resources
	lives = starting_lives


func can_afford(cost: int) -> bool:
	return cost >= 0 and resources >= cost


func spend(cost: int) -> bool:
	if cost < 0 or resources < cost:
		return false
	resources -= cost
	resources_changed.emit(resources)
	return true


func earn(amount: int) -> void:
	if amount <= 0:
		return
	resources += amount
	resources_changed.emit(resources)


func lose_lives(amount: int) -> void:
	if amount <= 0 or lives <= 0:
		return
	lives = maxi(0, lives - amount)
	lives_changed.emit(lives)
	if lives == 0:
		depleted.emit()


func is_depleted() -> bool:
	return lives <= 0


## Setzt Credits und Leben für eine neue Schlacht zurück.
func reset(starting_resources: int, starting_lives: int) -> void:
	resources = starting_resources
	lives = starting_lives
	resources_changed.emit(resources)
	lives_changed.emit(lives)
