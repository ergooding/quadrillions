## BuildingData — resource describing one building type.
## Add a type by creating a .tres in res://resources/building_data/ and listing it
## in main.gd. What it can do comes from its abilities.
class_name BuildingData
extends EntityData

## Pages of the build menu.
enum Category { CIVIC, MILITARY, DEFENSIVE }

## Page of the build menu it is on.
@export var category: Category = Category.CIVIC

## Footprint in grid cells (x = width, y = depth).
@export var footprint: Vector2i = Vector2i(1, 1)

## Seconds of work it takes one worker to put it up. For the next level of a
## building, how long the upgrade takes; that needs no workers.
@export var build_time: float = 15.0

## The next level of this building, or null. A level has the same id and footprint,
## and its cost is the price of the upgrade.
@export var upgrade: BuildingData = null

## True if only one may exist at a time (Town Hall).
@export var unique: bool = false


## What a building has cost in all that was placed as this type and then upgraded
## to a later level.
func cost_up_to(level: BuildingData) -> Dictionary:
	var total := cost
	var data := self
	while data != level and data.upgrade != null:
		data = data.upgrade
		total = Economy.sum(total, data.cost)
	return total
