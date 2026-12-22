## PlayerUnit — lightweight data object for one of the player's units, NOT a
## scene node. UnitManager owns them all and drives all logic.
class_name PlayerUnit
extends RefCounted

## Stats shared by every unit of this type.
var data: UnitData = null

var position: Vector3 = Vector3.ZERO
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var hp: float = 0.0

## Where it stands guard, and returns to after a fight.
var post: Vector3 = Vector3.ZERO

## The building that trained it, as an instance id, and which place around that
## building's rally flag is this unit's.
var trainer_id: int = 0
var place: int = 0

## The enemy it is fighting or going after, or null.
var target: HordeUnit = null

## Way to the target or the post, and the next point on it.
var path: PackedVector3Array = PackedVector3Array()
var path_index: int = 0

## Set when the way to the post must be worked out again.
var needs_path: bool = false

## Seconds until it looks around again, and until it can attack again.
var think_left: float = 0.0
var attack_cooldown: float = 0.0


func is_alive() -> bool:
	return hp > 0.0


func is_walking() -> bool:
	return path_index < path.size()
