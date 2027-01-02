## Difficulty — how many locals a whole campaign has, picked when it begins. Nothing else depends on
## it: each of them is as strong, and comes at the same time. See Campaign.danger_of.
class_name Difficulty
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
## How many there are, as a share of those on the hardest one: in waves and uprisings, in groups out
## in the world, and among the guards of settlements.
@export var locals: float = 1.0
