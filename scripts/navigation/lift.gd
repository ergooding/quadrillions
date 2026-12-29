## Lift — one elevator that works: from where to where it goes. Elevators keeps them, and
## NavManager leads the ways of the player's units over them.
class_name Lift
extends RefCounted

## Something wide may get on and off this far from the ends for others.
const FARTHEST: float = 3.0

var building: Node3D = null
var ability: ElevatorAbility = null
## The middle of the platform.
var platform: Vector3 = Vector3.ZERO
## Where one gets on and off, at the foot and on top of the cliff.
var foot: Vector3 = Vector3.ZERO
var head: Vector3 = Vector3.ZERO
## The heights of the platform there.
var low: float = 0.0
var high: float = 0.0


## The spot at one end for those who need more room than a cell, next to the platform.
func spot(is_top: bool, travel: Travel) -> Vector3:
	return NavManager.standable(head if is_top else foot, travel)


## False if there isn't enough room at both ends for those who travel in some way.
func serves(travel: Travel) -> bool:
	return spot(true, travel).distance_to(head) <= FARTHEST and (
		spot(false, travel).distance_to(foot) <= FARTHEST)


## True if another one goes to and from the same places.
func is_same(other: Lift) -> bool:
	return foot == other.foot and head == other.head and low == other.low and high == other.high


## Seconds for one way.
func ride_time() -> float:
	return (high - low) / (
		ability.speed * Progress.factor(StatBonus.Stat.ELEVATOR_SPEED))
