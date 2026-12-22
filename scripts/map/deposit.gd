## Deposit — a patch of rocks or trees on the map that a building can collect from.
class_name Deposit
extends Resource

## "stone" or "timber".
@export var resource: String = ""
@export var center: Vector2i = Vector2i.ZERO
@export var cell_count: int = 12
