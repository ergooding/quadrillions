## SceneryData — resource describing one type of thing that is scattered over the map,
## such as trees or rocks. A cell holds at most one; MapData keeps which.
## Add a type by creating a .tres in res://resources/scenery/ and listing it in
## MapGenerator, which decides where it goes. What it does comes from its abilities: see
## BlockAbility, DepositAbility and FellableAbility.
##
## The color of the type is the one on the minimap.
class_name SceneryData
extends EntityData

@export_group("Look")
## Every piece is made of all of these.
@export var parts: Array[SceneryPart] = []
## Every piece is also one of these, by chance.
@export var variants: Array[SceneryPart] = []

## What is left to see once it is used up, felled or burnt. Only a look: it holds nothing and
## stops nobody.
@export var remains: SceneryData = null

## How many pieces stand in a cell. 0 if whoever put it there draws it, like the huts.
@export var pieces: int = 1

## Each piece gets a random size in this range, times its proportions.
@export var min_size: float = 1.0
@export var max_size: float = 1.0
@export var proportions: Vector3 = Vector3.ONE

## Tint of the ground under it, instead of that of the ground itself; alpha is how strong
## it is. Transparent leaves the ground as it is.
@export var ground_color: Color = Color(1.0, 1.0, 1.0, 0.0)


## True if it hides what kind of ground it stands on.
func covers_ground() -> bool:
	return ground_color.a > 0.0
