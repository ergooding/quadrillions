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

## True if only one may exist at a time (Town Hall).
@export var unique: bool = false
