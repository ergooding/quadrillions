## PlayerUnit — lightweight data object for one of the player's units, NOT a
## scene node. UnitManager owns them all and drives all logic.
class_name PlayerUnit
extends RefCounted

## What the player last told it to do. Every order ends in GUARD, except
## PATROL and HOLD.
enum Order {
	GUARD,    ## go after enemies that come near its post, and then return to it
	MOVE,     ## go to its post without stopping to fight
	ADVANCE,  ## go to its post, and fight what it meets on the way
	ATTACK,   ## go after its prey until that is dead
	PATROL,   ## go back and forth between its post and patrol_from, and fight what it meets
	HOLD,     ## fight what it can reach, but never leave its post
}

## Stats shared by every unit of this type.
var data: UnitData = null

var position: Vector3 = Vector3.ZERO
var hp: float = 0.0

## Where it stands guard, and returns to after a fight.
var post: Vector3 = Vector3.ZERO

## Where it has been sent to work. It only goes back to its post without a task.
var has_task: bool = false
var task_spot: Vector3 = Vector3.ZERO

## True once the player has sent it somewhere itself, until its building's flag moves.
## Its post is where it was sent.
var was_sent: bool = false
## True until it gets there. It takes no other work on the way.
var is_under_way: bool = false

var order: Order = Order.GUARD
## The other end of its patrol.
var patrol_from: Vector3 = Vector3.ZERO
## Orders for after this one, the next one first. UnitOrders hands them out.
var queued: Array[UnitOrders.Order] = []
## The enemy it was ordered to attack, or null.
var prey: HordeUnit = null
## True after the player told it to stop or hold. It takes no work until its next order.
var is_off_duty: bool = false

## The building that trained it, as an instance id, and which place around that
## building's rally flag is this unit's.
var trainer_id: int = 0
var place: int = 0

## The enemy it is fighting or going after, or null.
var target: HordeUnit = null

## How it moves, and what it fights with. The weapon is null if it can't fight.
var mover: Mover = null
var weapon: Weapon = null

## Seconds that it still shows that it is working.
var work_shown: float = 0.0
## How far it has walked and worked, where it was drawn last and in which pose.
var walked: float = 0.0
var worked: float = 0.0
var pose: int = 0
var drawn_at: Vector3 = Vector3.INF

## Set when the way to the post or task must be worked out again.
var needs_path: bool = false

## Seconds until it heals those around it again, if it does that.
var mend_left: float = 0.0

## Seconds until it looks around again.
var think_left: float = 0.0


func _init(p_data: UnitData) -> void:
	data = p_data
	hp = max_health()
	mover = Mover.new(MoveAbility.of(data))
	var attack := AttackAbility.of(data)
	if attack != null:
		weapon = Weapon.new(attack, StatBonus.Stat.UNIT_DAMAGE)


## With the bonuses of now.
func max_health() -> float:
	return data.max_health * Progress.factor(StatBonus.Stat.UNIT_HEALTH)


## Have it look busy for a moment. Whoever gives it work calls this while it works.
func show_work() -> void:
	work_shown = 0.2


func is_alive() -> bool:
	return hp > 0.0


## False while an order of the player comes before any work.
func takes_work() -> bool:
	return is_alive() and not is_under_way and not is_off_duty and queued.is_empty()
