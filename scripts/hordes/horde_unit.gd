## HordeUnit — lightweight data object, NOT a scene node.
## HordeManager owns an Array[HordeUnit] and drives all logic.
## Rendering is handled by one PoseModel per type.
class_name HordeUnit
extends FlowBody

## Unit FSM states.
enum State { MOVING, ATTACKING, DEAD }

## Stats shared by every unit of this type.
var data: EnemyData = null

## Current hit-points.
var hp: float = 10.0

## Current FSM state.
var state: State = State.MOVING

## Building node this unit is currently attacking (null if none).
var attack_target: Node3D = null

## The player's unit it is fighting, or null. Takes precedence over attack_target.
var unit_target: PlayerUnit = null

## What it fights with.
var weapon: Weapon = null

## Set while an explosion throws it. It does nothing else then.
var flight: Flight = null
## Seconds in which it can't be thrown again.
var braced: float = 0.0

## Per-unit lateral offset so units don't march single-file.
## This is where the unit is drawn relative to position. It moves between
## preferred_offset and nothing, so units close up to fit between buildings.
var lateral_offset: Vector3 = Vector3.ZERO

## The offset used where there is room. Set once on spawn.
var preferred_offset: Vector3 = Vector3.ZERO

## The offset it is moving to. Looked up again every now and then.
var wanted_offset: Vector3 = Vector3.ZERO

## Seconds since it last moved, because in a large horde they take turns; see HordeManager.
var waited: float = 0.0

## It came with the final assault, or from one that did.
var is_of_assault: bool = false

## The height it is drawn at.
var floor_height: float = 0.0

## Seconds until it heals those around it again, if it does that.
var mend_left: float = 0.0

## How far it has walked, for its steps, and the pose it is drawn in.
var walked: float = 0.0
var pose: int = 0

## How much larger than others of its type it is. It is only a look.
var size: float = 1.0

## Facing direction used for multimesh transform basis.
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)


## Where it is drawn on the ground.
func drawn_position() -> Vector3:
	var result := position + lateral_offset
	result.y = 0.0
	return result
