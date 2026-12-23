## HordeUnit — lightweight data object, NOT a scene node.
## HordeManager owns an Array[HordeUnit] and drives all logic.
## Rendering is handled by a single MultiMeshInstance3D in HordeManager.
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

## Cooldown remaining before next attack tick (seconds).
var attack_cooldown: float = 0.0

## Per-unit lateral offset so units don't march single-file.
## This is where the unit is drawn relative to position. It moves between
## preferred_offset and nothing, so units close up to fit between buildings.
var lateral_offset: Vector3 = Vector3.ZERO

## The offset used where there is room. Set once on spawn.
var preferred_offset: Vector3 = Vector3.ZERO

## Facing direction used for multimesh transform basis.
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)


## Where it is drawn on the ground.
func drawn_position() -> Vector3:
	var result := position + lateral_offset
	result.y = 0.0
	return result
