## UnitManager — moves, fights with and draws the player's units.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## Each unit guards a post: it goes after enemies that come near the post and
## then walks back. The player's orders change that; see PlayerUnit.Order. Units find their way on a navmesh with the same gaps as the enemies' flow, so
## walls stop them just the same. One that is hurt and has nothing to fight goes after whoever did
## it, wherever that one is, unless it is on a Move or has to hold its place.
##
## A unit with a BlockAbility closes the natives' way where it stands. It is given cells as soon
## as it is sent somewhere (PlayerUnit.stand), and closes them a moment after it got there. It
## doesn't leave them to chase anybody but who hurt it. The player's other units walk past it.
class_name UnitManager
extends Node

## Emitted when one of the player's units has died.
signal unit_lost(unit: PlayerUnit)
## Emitted when a unit has been given other cells to close, or none. It may not be there yet.
signal stands_planned
## Emitted when a unit finds that it can't get close to where the player sent it.
signal way_missing(unit: PlayerUnit)
## Emitted when a unit begins a sweep that lands after its wind-up.
signal sweep_begun(unit: PlayerUnit, attack: AttackAbility, way: Vector3)

## Hard cap on units alive at once, across all types.
const MAX_UNITS: int = 200

## Slower than this, in world units per second, a unit stands.
const STANDING_SPEED: float = 0.3

## Seconds between two looks around. Finding targets and paths happens only then.
const THINK_INTERVAL: float = 0.25

## How many of the nearest enemies a unit checks for a way to reach them.
const TARGETS_TRIED: int = 3

## Natives that move are fought before native buildings that are up to this much closer.
const BUILDINGS_LAST: float = 100.0

## Distance between neighbors around a rally flag.
const POST_SPACING: float = 1.0
## This close to its enemy, a unit no longer waits for those it marches with.
const CHARGES_FROM: float = 6.0

## Whoever steps aside needs so much free ground ahead there.
const SEES_AHEAD: float = 0.5
## And this close to a bend in its way it doesn't.
const AT_BEND: float = 0.8

## A unit this close to the middle of its cells has got there.
const ARRIVED: float = 0.6

## A way that ends further from where a unit was sent than this doesn't get it there.
const FAR_OFF: float = 3.0

## How fast units that overlap move apart, in units/second.
const SEPARATION_SPEED: float = 1.5
## How far apart those stay who walk the same way.
const ROOM_ON_THE_WAY: float = 0.8

## The room a thrown unit keeps to walls. A little less than on the navmesh, on whose very
## edge it may stand.
const FLIGHT_MARGIN: float = 0.2
## Natives this close may touch a unit that climbs a cliff.
const CLIMBER_TOUCH: float = 4.0

# Injected by main.gd before add_child.
var horde_manager: HordeManager = null
## Draws the shots.
var shots: Shots = null

## Carries units up and down cliffs. Set right after this is made.
var elevators: Elevators = null

## Where the crowd darkens the ground and each other, or null.
var crowd_shade: CrowdShade = null
## Shows how they stir up the water, or null.
var wading: Wading = null

var units: Array[PlayerUnit] = []

## Where units would dig in if the player clicked now, or null. It shows like an order.
var trial: DigInPlan = null

## Draws each unit type, created when the type first appears.
var _models: Dictionary = {}   # UnitData -> PoseModel

## Shows how units die.
var deaths := Deaths.new()
## Set when buildings came or went, which may be where units stand.
var _check_stands: bool = false
var _traits: UnitTraits = null
var _crowding := Crowding.new()
var _barriers := Barriers.new()


func _ready() -> void:
	_traits = UnitTraits.new(self, horde_manager)
	_barriers.traded.connect(stands_planned.emit)
	deaths.shots = shots
	deaths.fluids = horde_manager.fluids
	add_child(deaths)
	NavManager.navmesh_updated.connect(_on_navmesh_updated)
	BuildGrid.buildings_changed.connect(func() -> void: _check_stands = true)
	Progress.unit_upgraded.connect(_on_unit_upgraded)
	Progress.changed.connect(func() -> void:
		for unit: PlayerUnit in units:
			unit.keep_share())
	Progress.assets_changed.connect(func() -> void:
		for unit: PlayerUnit in units:
			if not unit.is_double:
				unit.refresh())


func _exit_tree() -> void:
	# A unit and the enemy it fights refer to each other, which would keep both
	# in memory after a restart.
	for unit: PlayerUnit in units:
		unit.target = null
		unit.prey = null
		unit.assailant = null
		unit.ride = null
		unit.queued = []
		unit.march = null
		if unit.squad != null:
			unit.squad.forget_targets()


## Add a unit at a spot on the ground, guarding a place around a rally point.
func spawn(data: UnitData, at: Vector3, trainer: Node3D, rally: Vector3) -> PlayerUnit:
	_get_ready_for(data)
	var unit := PlayerUnit.new(data)
	unit.put_at(NavManager.standable(at, unit.travel) if unit.width() > 1 else at)
	unit.trainer_id = trainer.get_instance_id()
	unit.place = units.size()
	unit.think_left = randf() * THINK_INTERVAL
	units.append(unit)
	_begin_order(unit, PlayerUnit.Order.GUARD)
	unit.was_sent = false
	_give_place(unit, rally if unit.block != null else _free_place(unit, rally))
	return unit


## Make what the first of a type needs.
func _get_ready_for(data: UnitData) -> void:
	if _models.has(data):
		return
	_models[data] = PoseModel.new(data, crowd_shade)
	add_child(_models[data])
	_models[data].show_grafts(Progress.upgrades_of(data.id))
	deaths.prepare(data, _models[data])


## Put a double of a unit where it is. It stays there, fights nobody and takes no supplies.
func spawn_double(unit: PlayerUnit) -> PlayerUnit:
	var result := _make_double(unit.data)
	result.put_at(unit.position)
	result.mover.facing = unit.mover.facing
	result.order = PlayerUnit.Order.HOLD
	result.post = unit.position
	units.append(result)
	return result


func _make_double(data: UnitData) -> PlayerUnit:
	var result := PlayerUnit.new(data)
	result.is_double = true
	result.mover = Mover.new(null)
	result.weapon = null
	result.close_weapon = null
	return result


## Everybody of a type gets better at once, wherever they are.
func _on_unit_upgraded(id: String) -> void:
	for unit: PlayerUnit in units:
		if unit.data.id == id and not unit.is_double:
			var cells := 0 if unit.block == null else unit.block.cell_count()
			unit.refresh()
			if unit.block != null and unit.block.cell_count() != cells and not unit.stand.is_empty() and (
				unit.camp == null
			):
				_plan_stand(unit, _middle_of(unit.stand))   # it closes more cells now
				unit.needs_path = true
	for data: UnitData in _models:
		if data.id == id:
			_models[data].show_grafts(Progress.upgrades_of(id))
			deaths.prepare(data, _models[data])


## Give up the cells of units that are about to be sent somewhere together, so that they
## aren't in each other's way.
func make_room_for(group: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in group:
		unit.stand = []
	stands_planned.emit()


## Send units to a spot, which becomes their post. For the place of each in a group, see
## Formation. They don't stop for enemies, unless they are to fight on the way. front is where
## they are to look, or zero for to where the natives come from.
func order_move(
		group: Array[PlayerUnit], to: Vector3, fight: bool = false,
		front: Vector3 = Vector3.ZERO) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.ADVANCE if fight else PlayerUnit.Order.MOVE)
		unit.is_under_way = true
		_give_place(unit, to, front)


## Have units stand the other way around, on the spot they are on or going to.
func order_turn(group: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in group:
		if unit.block == null or unit.block.is_square:
			continue
		var area := StandPlanner.bounds_of(unit.stand)
		var is_along_x := area.size.x >= area.size.y
		var middle := unit.position if unit.stand.is_empty() else _middle_of(unit.stand)
		_begin_order(unit, PlayerUnit.Order.MOVE)
		unit.is_under_way = true
		_plan_stand(unit, middle, Vector2i.DOWN if is_along_x else Vector2i.RIGHT)


## Have units form a shield wall, or go back to standing loosely. They line up shoulder to shoulder
## across the way of the natives, in the middle of where they are, or of where they were going.
func order_shield_wall(group: Array[PlayerUnit], up: bool) -> void:
	var middle := Vector3.ZERO
	var front := Vector3.ZERO
	for unit: PlayerUnit in group:
		middle += (unit.post if unit.is_under_way else unit.position) / group.size()
		front += unit.mover.facing
	if horde_manager.way_at(middle) != Vector2.ZERO or front.length() < 0.1:
		front = Vector3.ZERO   # to where the natives come from
	if up:
		make_room_for(group)
	# Who is closest to the middle gets the place there, so that they don't cross each other.
	var order := group.duplicate()
	order.sort_custom(func(a: PlayerUnit, b: PlayerUnit) -> bool:
		return a.position.distance_squared_to(middle) < b.position.distance_squared_to(middle))
	for unit: PlayerUnit in order:
		if not up and not unit.is_walled:
			continue
		var goes_to := unit.post if unit.is_under_way else unit.position
		var queued := unit.queued
		_begin_order(unit, PlayerUnit.Order.MOVE if up or unit.is_under_way else PlayerUnit.Order.GUARD)
		unit.queued = queued
		unit.set_walled(up)
		if up:
			unit.is_under_way = true
			_plan_stand(unit, middle, Vector2i.ZERO, front)
		else:
			_plan_no_stand(unit)
			unit.post = goes_to


## Have units go back and forth between where they are and a spot, until their next order.
func order_patrol(group: Array[PlayerUnit], to: Vector3) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.PATROL)
		unit.is_under_way = true
		unit.patrol_from = unit.position
		_plan_no_stand(unit)
		unit.post = to


## Have units go after one enemy until it is dead. Then they guard the spot they got to.
## Only for units that can attack.
func order_attack(group: Array[PlayerUnit], enemy: HordeUnit) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.ATTACK)
		unit.prey = enemy
		unit.is_under_way = true
		_plan_no_stand(unit)


## Have units drop what they are doing and guard the spot where they are.
func order_stop(group: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, unit.order_at_rest())
		_stay(unit)


## Have units stay exactly where they are. They only fight what they can reach from there.
func order_hold(group: Array[PlayerUnit]) -> void:
	for unit: PlayerUnit in group:
		_begin_order(unit, PlayerUnit.Order.HOLD)
		_stay(unit)


## Where units would go to dig in at a spot, or null if they can't.
func plan_dig_in(group: Array[PlayerUnit], at: Vector3) -> DigInPlan:
	return DigInPlanner.plan(group, at, horde_manager.way_at(at), _cells_of_others(group))


## Show a plan as if it had been ordered. Null shows none.
func show_trial(plan: DigInPlan) -> void:
	if plan != trial:
		trial = plan
		stands_planned.emit()


## Send a unit to its place in a plan, to dig in there. The plan was made for all of them.
func order_dig_in(unit: PlayerUnit, plan: DigInPlan) -> void:
	_begin_order(unit, PlayerUnit.Order.MOVE)
	unit.is_under_way = true
	unit.is_off_duty = true
	unit.camp = plan.camp
	unit.post = plan.posts[unit]
	unit.stand = []
	if plan.stands.has(unit):
		# Something may have been built there since.
		unit.stand.assign(plan.stands[unit].filter(BuildGrid.is_free))
	stands_planned.emit()


## Finish digging in at once. For debug mode.
func finish_all() -> void:
	for unit: PlayerUnit in units:
		if unit.camp != null and unit.dug_for > 0.0 and not unit.is_dug_in():
			unit.dug_for = unit.dig_in.dig_time
			unit.arm(unit.dig_in.improved(AttackAbility.of(unit.data)))
		unit.pack_left = 0.0


## Everybody who is dug in together with a unit, itself included.
func army_of(unit: PlayerUnit) -> Array[PlayerUnit]:
	return units.filter(func(other: PlayerUnit) -> bool:
		return other == unit or (unit.camp != null and other.camp == unit.camp))


## Hand the units of a building that is gone to the one put back in its place.
func change_trainer(old_id: int, trainer: Node3D) -> void:
	for unit: PlayerUnit in units:
		if unit.trainer_id == old_id:
			unit.trainer_id = trainer.get_instance_id()


## Send a unit to work somewhere, instead of standing at its post.
func send(unit: PlayerUnit, to: Vector3) -> void:
	unit.has_task = true
	unit.is_under_way = false
	unit.task_spot = to
	unit.needs_path = true


## Have a unit stay where it is for its task.
func hold(unit: PlayerUnit) -> void:
	unit.task_spot = unit.position
	unit.mover.follow(PackedVector3Array())


## End a unit's task, so that it goes back to its post.
func release(unit: PlayerUnit) -> void:
	unit.has_task = false
	unit.needs_path = true


## How close a unit could get to a spot: where the way there ends.
func end_of_way(unit: PlayerUnit, to: Vector3) -> Vector3:
	var path := NavManager.find_path(unit.position, to, unit.travel)
	return unit.position if path.is_empty() else path[-1]


## The cells that units close, or are going to once they have got there, as
## PlayerUnit -> Array[Vector2i].
func planned_stands() -> Dictionary:
	var result: Dictionary = {}
	for unit: PlayerUnit in units:
		if not unit.is_alive():
			continue
		if trial != null and trial.posts.has(unit):
			if trial.stands.has(unit):
				result[unit] = trial.stands[unit]
		elif not unit.stand.is_empty():
			result[unit] = unit.stand
	return result


func _physics_process(delta: float) -> void:
	var at := Telemetry.now()
	if _check_stands:
		_check_stands = false
		_leave_built_up_stands()
	for unit: PlayerUnit in units:
		if unit.is_alive():
			if unit.ride != null and unit.ride.is_aboard:
				continue   # Elevators moves it
			if unit.mover.lift == null:
				unit.ride = null   # it no longer waits for one
			if unit.flight != null:
				_fly(unit, delta)
			else:
				unit.braced = maxf(unit.braced - delta, 0.0)
				_update_unit(unit, delta)
			_mend(unit, delta)
			_traits.tick(unit, delta)
	_traits.update(delta)
	at = Telemetry.lap(&"UnitManager/units", at)
	_crowding.update(units)
	_separate(delta)
	_barriers.keep_apart(units, _can_hit, delta)
	at = Telemetry.lap(&"UnitManager/keeping apart", at)
	_remove_dead()
	deaths.update(delta)
	at = Telemetry.lap(&"UnitManager/the dead", at)
	_update_meshes(delta)
	Telemetry.lap(&"UnitManager/drawing", at)


## Take health from a unit, less what its armor stops. Enemies call this. at is where it is hit,
## which says who falls first in a squad. blow says how they die if this kills them. types are
## those of the damage, as ArmorAbility.Damage. None goes through armor.
func damage(
		unit: PlayerUnit, amount: float, at: Vector3 = unit.position, blow: Blow = null,
		types: PackedInt32Array = []) -> void:
	if not unit.is_alive():
		return
	if blow != null and blow.cause == Blow.Cause.FIRE:
		_take(unit, amount, at, blow, types)
		return
	var sharers := _traits.sharers_with(unit)
	for other: PlayerUnit in sharers:
		if other == unit:
			_take(unit, amount / sharers.size(), at, blow, types)
		else:
			_take(other, amount / sharers.size(), other.nearest_spot(at), null, types)


func _take(
		unit: PlayerUnit, amount: float, at: Vector3, blow: Blow, types: PackedInt32Array) -> void:
	var taken := unit.damage_share() * AttackAbility.damage_to(
		unit.data, amount, types, 0.0, BuildGrid.has_stand(unit))
	var recorder := horde_manager.recorder
	if recorder != null:
		var by := horde_manager.attacker if blow == null or blow.cause != Blow.Cause.FIRE else null
		recorder.took(by, unit.data, minf(taken, unit.hp), taken >= unit.hp, at)
	if horde_manager.sounds != null and (blow == null or blow.cause != Blow.Cause.FIRE):
		horde_manager.sounds.unit_hit(unit.data, at, taken >= unit.hp)
	unit.hp -= taken
	unit.blow = blow if blow != null else Blow.new()
	unit.blow.force = taken * unit.data.members / unit.max_health()
	if unit.blow.cause != Blow.Cause.FIRE:
		_remember_attacker(unit)
	_traits.on_hurt(unit)
	if unit.is_alive() and unit.blow.cause != Blow.Cause.FIRE:
		horde_manager.fluids.hurt(
			unit.data, at, unit.data.height, unit.blow.way, minf(unit.blow.force, 1.0))
	_count_members(unit, at)
	if not unit.is_alive():
		var ability := BurstAbility.of(unit.data)
		if ability != null:
			_go_off(unit.position, ability, unit.count)


## Whoever hurt it first stays the one it goes after, for as long as that one goes on.
func _remember_attacker(unit: PlayerUnit) -> void:
	var by := instance_from_id(horde_manager.attacker_id) as HordeUnit
	if by == null or not _is_fightable(by) or unit.weapon == null:
		return
	if by != unit.assailant and _assailant_of(unit) != null:
		return
	unit.assailant = by
	unit.grudge_left = unit.data.strikes_back_for


## Who hurt a unit a moment ago and can still be fought, or null.
func _assailant_of(unit: PlayerUnit) -> HordeUnit:
	if unit.assailant == null or unit.grudge_left <= 0.0 or not _is_fightable(unit.assailant):
		return null
	return unit.assailant


## Hurt every unit around a spot, and everybody of a squad that is in it. attack is what did it, if
## that is better against some.
func blast(
		at: Vector3, radius: float, full: float, types: PackedInt32Array,
		attack: AttackAbility = null) -> void:
	for unit: PlayerUnit in units:
		var amount := full if attack == null else full * attack.force_on(unit.data)
		if unit.squad == null:
			var spot := unit.nearest_spot(at)
			if spot.distance_to(at) <= radius:
				damage(unit, amount, spot, Blow.new(Blow.Cause.BLAST, spot - at), types)
			continue
		# Nobody can lose more than their own share of the health.
		var most := unit.max_health() / unit.data.members
		for spot: Vector3 in unit.bodies():
			if spot.distance_to(at) <= radius:
				damage(unit, minf(amount, most), spot, Blow.new(Blow.Cause.BLAST, spot - at), types)


## Throw the units around a spot, or for a sweep those in front of whoever strikes there. In a
## squad everybody flies for themselves and walks back into line. It goes on closing the way.
## A single one that closes the way stands too firmly.
func push(at: Vector3, force: Push, facing: Vector3 = Vector3.ZERO) -> void:
	for unit: PlayerUnit in units:
		var move := unit.mover.ability
		if not unit.is_alive() or move == null or (unit.ride != null and unit.ride.is_aboard):
			continue
		if unit.squad != null:
			for member: Squad.Member in unit.squad.members:
				if member.braced > 0.0:
					continue
				var thrown := force.velocity_at(at, member.position, move.weight, facing)
				if thrown == Vector3.ZERO:
					continue
				if member.flight != null:
					member.flight.add(thrown)
				else:
					member.flight = Flight.new(thrown, FLIGHT_MARGIN, false, true)
					member.target = null
			continue
		if unit.braced > 0.0 or BuildGrid.has_stand(unit):
			continue
		var velocity := force.velocity_at(at, unit.position, move.weight, facing)
		if velocity == Vector3.ZERO:
			continue
		if unit.flight != null:
			unit.flight.add(velocity)
			continue
		unit.flight = Flight.new(velocity, FLIGHT_MARGIN + (unit.width() - 1) * 0.5, false)
		unit.target = null
		unit.mover.follow(PackedVector3Array())


func _fly(unit: PlayerUnit, delta: float) -> void:
	unit.position = unit.flight.move(unit.position, delta)
	if not unit.flight.is_going_on():
		unit.flight = null
		unit.braced = Flight.BRACED
		# On with whatever it was doing.
		unit.needs_path = true


## Let members of a squad fall, or get up again if it was healed.
func _count_members(unit: PlayerUnit, at: Vector3) -> void:
	if unit.squad != null and unit.is_alive():
		for fallen: Squad.Member in unit.squad.set_count(unit.members_left(), at):
			_show_death_of(fallen, unit)


## The nearest unit that an attack can hit from a spot at a height, or null.
## A larger one that they shoot at already keeps their fire while light ones run past it.
func nearest_in_reach(
	attack: AttackAbility, from: Vector3, height: float, last_target: int = 0
) -> PlayerUnit:
	var nearest: PlayerUnit = null
	var kept: PlayerUnit = null
	var nearest_distance := INF
	for unit: PlayerUnit in units:
		var spot := unit.nearest_spot(from)
		var distance := from.distance_to(spot)
		if (
			distance < nearest_distance and unit.is_alive()
			and attack.can_reach(from, height, spot)
		):
			nearest_distance = distance
			nearest = unit
		if unit.get_instance_id() == last_target and unit.is_larger() and (
			unit.is_alive() and attack.can_reach(from, height, spot)
		):
			kept = unit
	return nearest if kept == null or nearest.is_larger() else kept


func _go_off(at: Vector3, ability: BurstAbility, count: KillCount) -> void:
	if ability.push != null:
		horde_manager.explode(at, ability.push, ability.color)
	else:
		horde_manager.burst.emit(at, ability.radius, ability.color)
	horde_manager.blast(
		at, ability.radius, ability.damage * Progress.factor(StatBonus.Stat.UNIT_DAMAGE),
		ability.types, count)
	if ability.ignites:
		horde_manager.ignited.emit(at, ability.radius, 1.0, true)
	_traits.scatter(at, ability)


func _mend(unit: PlayerUnit, delta: float) -> void:
	var mend := MendAbility.of(unit.data)
	if mend == null:
		return
	unit.mend_left -= delta
	if unit.mend_left > 0.0:
		return
	unit.mend_left = mend.interval
	if mend_around(unit.position, mend):
		unit.work_shown = mend.interval


## Heal every unit around a spot. Returns true if somebody needed it.
func mend_around(at: Vector3, mend: MendAbility) -> bool:
	var helps := false
	for other: PlayerUnit in units:
		if not other.is_alive() or other.distance_to(at) > mend.radius:
			continue
		helps = helps or other.hp < other.max_health()
		# As much for everybody of a squad. Those who fell get up again.
		var standing := other.bodies().size()
		heal(other, mend.amount * (standing + mend.for_fallen * (other.data.members - standing)))
	if mend.buildings > 0.0:
		for building: Node3D in BuildGrid.buildings_around(at, mend.radius, true):
			var full: float = BuildGrid.full_health_of(building)
			helps = helps or BuildGrid.get_health(building) < full
			BuildGrid.mend_building(building, mend.buildings)
	return helps


## Give a unit health back, up to all it had. In a squad some may get up again.
func heal(unit: PlayerUnit, amount: float) -> void:
	unit.hp = maxf(unit.hp, minf(unit.hp + amount, unit.max_health()))
	_count_members(unit, unit.position)


# ---------------------------------------------------------------------------
# Posts
# ---------------------------------------------------------------------------

## The first place around a flag that nobody guards already. See Shelter.places.
func _free_place(newcomer: PlayerUnit, rally: Vector3) -> Vector3:
	var near := units.filter(func(unit: PlayerUnit) -> bool:
		return unit != newcomer and unit.is_alive() and unit.block == null and (
			unit.post.distance_to(rally) < POST_SPACING * (sqrt(units.size()) + 2.0) * 2.0))
	var places := Shelter.places(rally, near.size() + 1, POST_SPACING)
	for place: Vector3 in places:
		if not near.any(func(unit: PlayerUnit) -> bool:
			return unit.post.distance_to(place) < POST_SPACING * 0.6):
			return place
	return places[-1]


## Forget the last order. Whoever gave the unit work must be told as well.
func _begin_order(unit: PlayerUnit, order: PlayerUnit.Order) -> void:
	if unit.camp != null:
		# Packing up takes as long as is fair for how far it had got.
		unit.pack_left = unit.dig_in.pack_time * minf(unit.dug_for / unit.dig_in.dig_time, 1.0)
		unit.leave_camp()
	unit.mover.pace = INF
	unit.mover.held = 1.0
	unit.march = null
	unit.together = null
	unit.has_checked_way = false
	unit.order = order
	unit.prey = null
	unit.target = null
	unit.assailant = null
	unit.strikes_back = false
	unit.has_task = false
	unit.was_sent = true
	unit.is_under_way = false
	unit.is_off_duty = false
	unit.room_at = Vector3.INF
	unit.waits_for = null
	unit.slips_past = null
	unit.has_slipped = false
	unit.queued = []
	unit.needs_path = true


func _stay(unit: PlayerUnit) -> void:
	unit.is_off_duty = true
	if unit.block == null:
		unit.post = Shelter.snap(unit.position)   # nobody stays in water
	elif not BuildGrid.has_stand(unit) or unit.stand.is_empty():
		_plan_stand(unit, unit.position)
	unit.mover.follow(PackedVector3Array())


## Give a unit its place at a spot it is sent to.
func _give_place(
		unit: PlayerUnit, at: Vector3, front: Vector3 = Vector3.ZERO) -> void:
	if unit.block != null:
		_plan_stand(unit, at, Vector2i.ZERO, front)
	else:
		unit.post = at


## Give a unit cells to close at a spot, beside those of other units. Without an axis it lines
## up across the way of the natives, or from one side of a gap to the other.
func _plan_stand(
		unit: PlayerUnit, at: Vector3, axis: Vector2i = Vector2i.ZERO,
		front: Vector3 = Vector3.ZERO) -> void:
	var taken := _cells_of_others([unit])
	var length := unit.block.line_length
	var natives_go := horde_manager.way_at(at)
	if front != Vector3.ZERO:
		natives_go = Vector2(-front.x, -front.z)
	if unit.block.is_square:
		unit.stand = StandPlanner.find_square(at, length, taken)
		unit.post = at if unit.stand.is_empty() else _middle_of(unit.stand)
		if natives_go != Vector2.ZERO:
			unit.stand_facing = -Vector3(natives_go.x, 0.0, natives_go.y).normalized()
		stands_planned.emit()
		return
	if axis == Vector2i.ZERO:
		axis = StandPlanner.axis_at(at, length, natives_go)
	unit.stand = StandPlanner.find(at, length, axis, taken, natives_go, unit.block.abreast)
	unit.post = at if unit.stand.is_empty() else _middle_of(unit.stand)
	# It looks to where they come from.
	var across := Vector3(axis.y, 0.0, axis.x)
	var is_from_behind := across.dot(Vector3(natives_go.x, 0.0, natives_go.y)) > 0.0
	unit.stand_facing = -across if is_from_behind else across
	stands_planned.emit()


## The cells that everybody else closes or is going to, as the keys.
func _cells_of_others(group: Array[PlayerUnit]) -> Dictionary:
	var result: Dictionary = {}
	for unit: PlayerUnit in units:
		if unit.is_alive() and unit not in group:
			for cell: Vector2i in unit.stand:
				result[cell] = true
	return result


func _plan_no_stand(unit: PlayerUnit) -> void:
	if not unit.stand.is_empty():
		unit.stand = []
		stands_planned.emit()


## Something was built where units stand or are going to. They look for another spot nearby.
## In a ring the building closes those cells now.
func _leave_built_up_stands() -> void:
	for unit: PlayerUnit in units:
		var left := unit.stand.filter(BuildGrid.is_free)
		if left.size() == unit.stand.size():
			continue
		if unit.camp != null and not left.is_empty():
			unit.stand = left
			if not unit.block.is_square:
				unit.post = BuildGrid.cell_to_world_center(left[left.size() / 2], Vector2i.ONE)
			unit.needs_path = true
			stands_planned.emit()
		else:
			unit.leave_camp()
			_plan_stand(unit, _middle_of(unit.stand))
			unit.needs_path = true


static func _middle_of(cells: Array[Vector2i]) -> Vector3:
	var area := StandPlanner.bounds_of(cells)
	return BuildGrid.cell_to_world_center(area.position, area.size)


# ---------------------------------------------------------------------------
# Behavior
# ---------------------------------------------------------------------------

func _update_unit(unit: PlayerUnit, delta: float) -> void:
	unit.pack_left = maxf(unit.pack_left - delta, 0.0)
	if unit.pack_left == 0.0 and BuildGrid.has_stand(unit) and (
		BuildGrid.stands()[unit] != unit.stand
	):
		BuildGrid.leave_stand(unit)
	if unit.weapon != null:
		_swing(unit, unit.weapon, delta)
	if unit.close_weapon != null:
		_swing(unit, unit.close_weapon, delta)
	unit.think_left -= delta
	if unit.think_left <= 0.0:
		unit.think_left += THINK_INTERVAL
		_think(unit)
	if unit.squad != null:
		_attack_as_squad(unit)
	var stops_to_fight := unit.target != null and _is_fightable(unit.target) and _can_hit(
		unit, unit.target
	)
	if unit.is_winding_up():
		_follow_target(unit)   # it stays where it is until the blow has landed
	elif stops_to_fight and unit.squad == null:
		_attack(unit)
		_go_to_room(unit, delta)
	elif unit.room_at != Vector3.INF or unit.waits_for != null:
		_go_to_room(unit, delta)
	elif unit.pack_left > 0.0:
		unit.show_work()
	# On guard a squad gets to its place first, and fights what is beside its way.
	elif not stops_to_fight or (
		unit.order in [PlayerUnit.Order.GUARD, PlayerUnit.Order.HOLD] and not unit.strikes_back
	):
		if unit.squad == null or not unit.squad.is_scattered():
			unit.position = unit.mover.walk(unit.position, delta)
			if unit.march != null and unit.mover.is_walking() and unit.mover.lift == null:
				_step_aside(unit, delta)
			_break_through(unit)
			if unit.mover.lift != null:
				elevators.wait(unit, unit.mover.lift)
		# The end of the way to an enemy is not where it was sent.
		if (
			unit.is_under_way and unit.target == null
			and not unit.needs_path and not unit.mover.is_walking()
		):
			if unit.order == PlayerUnit.Order.PATROL:
				var turned_at := unit.post
				unit.post = unit.patrol_from
				unit.patrol_from = turned_at
				unit.needs_path = true
			else:
				unit.is_under_way = false
				unit.order = unit.order_at_rest()
	if unit.camp != null:
		_dig(unit, delta)
	if unit.block != null:
		_settle(unit, delta)
	if unit.squad != null:
		if BuildGrid.has_stand(unit) or _is_at_stand(unit):
			var cells: Array[Vector2i] = BuildGrid.stands().get(unit, unit.stand)
			unit.squad.line_up(cells, unit.stand_facing, unit.camp)
		else:
			unit.squad.follow(unit.position)
		unit.squad.walk(unit.mover.speed_now(), _leash_of(unit), delta)


## A weapon goes on for a moment. A sweep that it began may land.
func _swing(unit: PlayerUnit, weapon: Weapon, delta: float) -> void:
	weapon.tick(delta)
	if weapon.has_landed:
		var before := horde_manager.felled
		var force := weapon.damage()
		weapon.stored = 0.0   # whom it kills now counts for the next one
		horde_manager.sweep(unit.position, weapon.aim, force, weapon.ability, unit.count)
		if weapon.ability.look != null:
			shots.fan(_muzzle_of(unit.data, unit.position, unit.position + weapon.aim), weapon.aim,
				weapon.ability)
		else:
			_sound_strike(unit, weapon)
		_traits.feed(unit, horde_manager.felled - before)


## A blast that is building up stays on whom it is for, for as long as that one lives.
func _follow_target(unit: PlayerUnit) -> void:
	var weapon := unit.weapon_shown
	if weapon == null or not weapon.ability.follows_target:
		return
	if unit.target != null and _is_fightable(unit.target):
		unit.mover.face(unit.target.spot_towards(unit.position) - unit.position)
		weapon.aim = unit.mover.facing


func _sound_strike(unit: PlayerUnit, weapon: Weapon, from: Vector3 = unit.position) -> void:
	if horde_manager.sounds != null and not weapon.ability.is_ranged():
		horde_manager.sounds.struck(unit, unit.data, from)


## What it walks through breaks down, and leaves the way open for everybody.
func _break_through(unit: PlayerUnit) -> void:
	if unit.travel == null or unit.travel.breaks.is_empty() or not unit.mover.is_walking():
		return
	var broken := unit.travel.cells_at(unit.position).filter(func(cell: Vector2i) -> bool:
		return Terrain.map.is_blocked(cell) and unit.travel.breaks.has(Terrain.map.scenery_at(cell).id))
	if not broken.is_empty():
		Terrain.clear(broken)


## Whoever is in its place digs in, also while it fights.
func _dig(unit: PlayerUnit, delta: float) -> void:
	if unit.is_dug_in() or unit.is_under_way or unit.position.distance_to(unit.post) > ARRIVED:
		return
	unit.dug_for += delta
	unit.show_work()
	if unit.is_dug_in():
		unit.arm(unit.dig_in.improved(AttackAbility.of(unit.data)))


## How far members leave their places to fight.
func _leash_of(unit: PlayerUnit) -> float:
	var is_out_to_fight := unit.strikes_back or (
		unit.is_under_way and unit.order != PlayerUnit.Order.MOVE)
	return Squad.CHARGE if is_out_to_fight else Squad.LUNGE


func _is_at_stand(unit: PlayerUnit) -> bool:
	return (
		not unit.stand.is_empty() and not unit.needs_path and not unit.mover.is_walking()
		and unit.position.distance_to(unit.post) <= ARRIVED
	)


## Close the way once a unit has been at its place for a moment.
func _settle(unit: PlayerUnit, delta: float) -> void:
	if BuildGrid.has_stand(unit):
		return
	if not _is_at_stand(unit):
		unit.settle_left = unit.block.settle_time
		# It can't get there. Then it stands as close as it got.
		if (
			not unit.stand.is_empty() and unit.target == null and not unit.is_under_way
			and not unit.needs_path and not unit.mover.is_walking()
		):
			unit.leave_camp()
			_plan_stand(unit, unit.position)
			unit.needs_path = true
		return
	unit.settle_left -= delta
	if unit.settle_left <= 0.0:
		BuildGrid.take_stand(unit, unit.stand)
		if unit.target == null and not unit.block.is_square:
			unit.mover.face(unit.stand_facing)


func _think(unit: PlayerUnit) -> void:
	var was_busy := unit.target != null
	if unit.prey != null and not _is_fightable(unit.prey):
		# Its order is done.
		unit.prey = null
		unit.order = unit.order_at_rest()
		unit.is_under_way = false
		unit.post = Shelter.snap(unit.position)
		if unit.block != null:
			_plan_stand(unit, unit.position)
	_traits.think(unit)
	if unit.march != null:
		unit.march.guide(unit, unit.mover)
		if unit.target != null and unit.distance_to(unit.target.drawn_position()) <= CHARGES_FROM:
			unit.mover.held = 1.0
			unit.mover.pace = INF
	unit.grudge_left = maxf(unit.grudge_left - THINK_INTERVAL, 0.0)
	unit.avoids_left -= THINK_INTERVAL
	if unit.avoids_left <= 0.0:
		unit.avoids = null
	unit.assailant = _assailant_of(unit)
	unit.target = _choose_target(unit)
	if unit.target == null:
		unit.strikes_back = false
	if unit.target == null and (was_busy or unit.needs_path):
		var goal := unit.task_spot if unit.has_task else unit.post
		var path := _find_way(unit, goal)
		if not unit.has_checked_way and not path.is_empty():
			unit.has_checked_way = true
			if unit.is_under_way and path[-1].distance_to(goal) > FAR_OFF:
				way_missing.emit(unit)
		unit.mover.follow(path)
		# Without any way the navmesh isn't ready yet. Try again, rather than have arrived.
		unit.needs_path = (
			path.is_empty() and unit.mover.can_move()
			and unit.position.distance_to(goal) > ARRIVED
		)
	else:
		unit.needs_path = false


## Around the large ones who stand, if there is a way. Otherwise it waits behind them.
func _path_for(
	unit: PlayerUnit, goal: Vector3, travel: Travel, is_to_hit: bool = false
) -> PackedVector3Array:
	var path := NavManager.find_path(unit.position, goal, travel)
	var barriers := _barriers.around(unit)
	if path.is_empty() or barriers.is_empty():
		return path
	var past := NavManager.find_path(unit.position, goal, travel, barriers)
	if past.is_empty():
		return path
	var further_off := Barriers.FURTHER_OFF
	if is_to_hit:
		further_off = maxf(
			unit.weapon.ability.longest_reach(Terrain.ground_height(past[-1])) - further_off, further_off)
	if past[-1].distance_to(goal) > path[-1].distance_to(goal) + further_off or (
		_length_of(past, unit.position)
		> _length_of(path, unit.position) * Barriers.LONGER + Barriers.LONGER_BY
	):
		return path
	return past


static func _length_of(path: PackedVector3Array, from: Vector3) -> float:
	var result := 0.0
	for point: Vector3 in path:
		result += from.distance_to(point)
		from = point
	return result


## The way of a unit to a spot. Those who march together all take one that each of them can go,
## unless it doesn't get them there.
func _find_way(unit: PlayerUnit, goal: Vector3) -> PackedVector3Array:
	if unit.together != null and unit.is_under_way:
		var spot := NavManager.standable(goal, unit.together)
		var shared := _path_for(unit, spot, unit.together)
		if not shared.is_empty() and shared[-1].distance_to(spot) < ARRIVED:
			# The last bit to its own place.
			var own := NavManager.standable(goal, unit.travel)
			if own != spot:
				shared.append_array(NavManager.find_path(shared[-1], own, unit.travel))
			return shared
	return _path_for(unit, NavManager.standable(goal, unit.travel), unit.travel)


## The enemy it was ordered to attack, or else the nearest one worth fighting: one it
## can hit from here, whoever hurt it a moment ago, or one near its post that it can get to. Sets
## the path to it.
## Enemies it is touching fight back, also if it can't fight itself.
func _choose_target(unit: PlayerUnit) -> HordeUnit:
	if unit.is_climbing():
		for enemy: HordeUnit in horde_manager.index.around(unit.position, CLIMBER_TOUCH):
			if unit.distance_to(enemy.drawn_position()) <= enemy.data.unit_reach:
				horde_manager.engage(enemy, unit)
		return null
	var guard_sq := unit.data.guard_range * unit.data.guard_range
	# On its way it looks around itself.
	var advances := unit.advances()
	if unit.slips_past != null and (
		not advances or not _is_fightable(unit.slips_past)
		or unit.has_behind(unit.slips_past.position)
	):
		unit.slips_past = null
	var is_passing := unit.slips_past != null or (
		unit.is_under_way and unit.order == PlayerUnit.Order.MOVE)
	var middle := unit.position if advances else unit.post
	var near_post: Array[HordeUnit] = []
	var in_reach: HordeUnit = null
	var in_reach_distance := INF
	# Most of those who close the way don't leave it to chase anybody.
	var chases := unit.block == null or unit.block.chases or advances
	var height := Terrain.ground_height(unit.position)
	var looks := maxf(
		middle.distance_to(unit.position) + unit.data.guard_range,
		unit.weapon.ability.longest_reach(height) if unit.weapon != null else 0.0
	)
	var enemies := horde_manager.index.around(unit.position, looks)
	if unit.squad != null:
		in_reach = _choose_squad_targets(unit, enemies, is_passing)
	for enemy: HordeUnit in enemies:
		var spot := enemy.spot_towards(unit.position)
		var distance := unit.distance_to(spot)
		if distance <= enemy.data.unit_reach:
			horde_manager.engage(enemy, unit)
		if unit.weapon == null or is_passing or unit.prey != null:
			continue
		if advances and unit.has_slipped and unit.has_behind(enemy.position):
			continue   # others have them
		if enemy.is_building():
			distance += BUILDINGS_LAST
		if unit.squad == null and distance < in_reach_distance and unit.weapon.ability.can_reach(
			unit.position, height, spot
		):
			in_reach = enemy
			in_reach_distance = distance
		elif chases and (
			middle.distance_squared_to(enemy.position) <= guard_sq
			and (
				horde_manager.may_connect(unit.position, enemy.position)
				or NavManager.is_shallow(BuildGrid.world_to_cell(unit.position)))
		):
			near_post.append(enemy)
	var from := unit.position
	if unit.prey != null:
		if not _can_hit(unit, unit.prey):
			unit.mover.follow(_path_for(unit, unit.prey.spot_towards(from), unit.travel, true))
		return unit.prey
	if (
		in_reach != null or not unit.mover.can_move() or unit.order == PlayerUnit.Order.HOLD
	):
		return in_reach

	if unit.assailant != null and not is_passing and _go_after(
		unit, unit.assailant, maxf(unit.data.guard_range, from.distance_to(unit.assailant.position))
	):
		unit.strikes_back = true
		return unit.assailant

	near_post.sort_custom(func(a: HordeUnit, b: HordeUnit) -> bool:
		if unit.avoids != null and (a == unit.avoids) != (b == unit.avoids):
			return b == unit.avoids
		if a.is_building() != b.is_building():
			return b.is_building()
		return from.distance_squared_to(a.position) < from.distance_squared_to(b.position))
	for enemy: HordeUnit in near_post.slice(0, TARGETS_TRIED):
		if _go_after(unit, enemy, unit.data.guard_range):
			return enemy
	return null


## Set out to an enemy, if there is a way of at most twice so far. Returns false if there is none.
func _go_after(unit: PlayerUnit, enemy: HordeUnit, how_far: float) -> bool:
	var goal := enemy.spot_towards(unit.position)
	var path := _path_for(unit, goal, unit.travel, true)
	if not _leads_to(path, unit.position, goal, unit, how_far * 2.0):
		return false
	unit.mover.follow(path)
	BuildGrid.leave_stand(unit)
	return true


## True if a path ends close enough to hit something at a spot, without a long
## way around walls.
func _leads_to(
		path: PackedVector3Array, from: Vector3, goal: Vector3, unit: PlayerUnit,
		longest: float) -> bool:
	if path.is_empty():
		return false
	var attack := unit.weapon.ability
	# One that can't hit what is too close stops before the end.
	if path[-1].distance_to(goal) >= attack.least_reach and not attack.can_reach(
		path[-1], Terrain.ground_height(path[-1]), goal
	):
		return false
	return _length_of(path, from) <= longest


## Let everybody of a squad pick an enemy they can hit, not all the same one. Returns one that
## somebody fights, or null.
func _choose_squad_targets(
		unit: PlayerUnit, enemies: Array[HordeUnit], is_passing: bool) -> HordeUnit:
	var squad := unit.squad
	squad.forget_targets()
	if unit.weapon == null or is_passing:
		return null
	var attack := unit.weapon.ability
	var leash := _leash_of(unit)
	var looks := attack.longest_reach(Terrain.ground_height(unit.position))
	# A little less than they reach, so that they get close enough for certain.
	var hand_reach := attack.reach * 0.9 + leash
	if not attack.is_ranged():
		looks += minf(leash, Squad.CHARGES_AT)
	var near := enemies.filter(func(enemy: HordeUnit) -> bool:
		var closest := unit.nearest_spot(enemy.drawn_position())
		return closest.distance_to(enemy.spot_towards(closest)) <= looks)
	var dealt: Dictionary = {}   # enemy -> damage it is about to get
	var found: HordeUnit = null
	for member: Squad.Member in squad.members:
		if member.flight != null:
			continue
		var best_distance := INF
		var height := Terrain.ground_height(member.position)
		for enemy: HordeUnit in near:
			var at := enemy.spot_towards(member.position)
			var distance := member.position.distance_to(at)
			if enemy.is_building():
				distance += BUILDINGS_LAST * 0.5
			if enemy == unit.prey:
				distance -= BUILDINGS_LAST * 2.0
			elif dealt.get(enemy, 0.0) >= enemy.hp:
				distance += BUILDINGS_LAST   # others will see to it
			if distance >= best_distance:
				continue
			# Hand to hand they may take a step towards it.
			if attack.is_ranged() and not attack.can_reach(member.position, height, at):
				continue
			if not attack.is_ranged() and member.place.distance_to(at) > hand_reach:
				continue
			best_distance = distance
			member.target = enemy
		if member.target != null:
			found = member.target
			dealt[found] = dealt.get(found, 0.0) + member.weapon.damage()
	return found


## Everybody of a squad hits their own enemy.
func _attack_as_squad(unit: PlayerUnit) -> void:
	for member: Squad.Member in unit.squad.members:
		if member.target == null:
			continue
		if not _is_fightable(member.target):
			member.target = null
			continue
		var at := member.target.spot_towards(member.position)
		if member.weapon.is_ready() and member.weapon.ability.can_reach(
			member.position, Terrain.ground_height(member.position), at
		):
			member.weapon.attack(
				member.target, at, horde_manager, shots, _muzzle_of(unit.data, member.position, at))
			_sound_strike(unit, member.weapon, member.position)


## Where a shot at a spot leaves somebody.
static func _muzzle_of(data: UnitData, from: Vector3, at: Vector3) -> Vector3:
	return Terrain.lift(from) + Vector3.UP * data.height * 0.75 + from.direction_to(at) * data.radius


func _is_fightable(enemy: HordeUnit) -> bool:
	return enemy.state != HordeUnit.State.DEAD


func _can_hit(unit: PlayerUnit, enemy: HordeUnit) -> bool:
	if unit.squad != null:
		return unit.squad.is_fighting()
	return unit.weapon.ability.can_reach(
		unit.position, Terrain.ground_height(unit.position), enemy.spot_towards(unit.position)
	)


func _attack(unit: PlayerUnit) -> void:
	var at := unit.target.spot_towards(unit.position)
	unit.mover.face(at - unit.position)
	var weapon := unit.weapon
	if unit.close_weapon != null and unit.close_weapon.ability.can_reach(
		unit.position, Terrain.ground_height(unit.position), at
	):
		weapon = unit.close_weapon
	if weapon.is_ready():
		unit.weapon_shown = weapon
		if weapon.ability.is_sweep():
			weapon.begin_sweep(unit.mover.facing)
			sweep_begun.emit(unit, weapon.ability, unit.mover.facing)
			if horde_manager.sounds != null and weapon.ability.look != null:
				horde_manager.sounds.builds_up(unit.position, weapon.ability.look)
			return
		var ability := BurstAbility.of(unit.data)
		if ability != null and ability.on_contact:
			unit.hp = 0.0
			_go_off(unit.position, ability, unit.count)
			return
		var before := horde_manager.felled
		weapon.attack(
			unit.target, at, horde_manager, shots, _muzzle_of(unit.data, unit.position, at))
		_sound_strike(unit, weapon)
		var look := weapon.ability.look
		if look != null and look.build_up != null and horde_manager.sounds != null:
			horde_manager.sounds.draws(unit.position, look, weapon.interval)
		_traits.feed(unit, horde_manager.felled - before)


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

## Let others of its group pass, or get past them. See Passing.
func _step_aside(unit: PlayerUnit, delta: float) -> void:
	# As slow as it walks on this ground, so that it always gets further on its way.
	var step := unit.march.passing.aside(unit) * unit.mover.ground_pace * delta
	if step == Vector3.ZERO:
		if unit.is_aside:
			# Around whatever is between here and the way it was on.
			unit.is_aside = false
			unit.needs_path = true
		return
	if unit.position.distance_to(unit.mover.next_spot()) < AT_BEND:
		return   # it has to get around the corner first
	var next := unit.position + step
	if not NavManager.is_open_line(next, next + unit.mover.facing * SEES_AHEAD, unit.travel):
		return
	unit.position = next
	unit.is_aside = true
	if unit.squad != null and not unit.march.passing.passing.has(unit):
		unit.squad.step_aside(step)


## Go where Crowding found room, while it fights or waits.
func _go_to_room(unit: PlayerUnit, delta: float) -> void:
	if unit.room_at == Vector3.INF:
		return
	var next := unit.position.move_toward(unit.room_at, unit.mover.speed * unit.mover.ground_pace * delta)
	if next.is_equal_approx(unit.room_at) or not NavManager.is_open_to(
		BuildGrid.world_to_cell(next), unit.travel
	):
		unit.room_at = Vector3.INF
	if NavManager.is_open_to(BuildGrid.world_to_cell(next), unit.travel):
		unit.position = next


## Push apart units that overlap, so that a squad doesn't look like one unit.
## Units standing at their post stay where they are, and so do those holding theirs.
func _separate(delta: float) -> void:
	# Who is where, so that nobody has to look at everybody.
	var side := maxf(1.0, ROOM_ON_THE_WAY)
	for unit: PlayerUnit in units:
		if unit.squad == null:
			side = maxf(side, unit.data.radius * 2.0)
	var squares: Dictionary = {}   # square -> places in units
	for i: int in range(units.size()):
		if units[i].squad == null:
			var square := Vector2i((Vector2(units[i].position.x, units[i].position.z) / side).floor())
			if not squares.has(square):
				squares[square] = PackedInt32Array()
			squares[square].append(i)
	for i: int in range(units.size()):
		var unit := units[i]
		# Squads walk in a column, and others may pass through.
		if unit.squad != null or unit.flight != null or unit.ride != null or unit.width() > 1:
			continue
		if unit.target == null and not unit.mover.is_walking():
			continue
		if unit.order == PlayerUnit.Order.HOLD or unit.room_at != Vector3.INF:
			continue
		var push := Vector3.ZERO
		var near := PackedInt32Array()
		var middle := Vector2i((Vector2(unit.position.x, unit.position.z) / side).floor())
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				near.append_array(squares.get(middle + Vector2i(x, y), PackedInt32Array()))
		for j: int in near:
			if i == j:
				continue
			var offset := unit.position - units[j].position
			var room := unit.data.radius + units[j].data.radius
			# Those who go the same way each keep a spot of their own. Others only pass.
			var goes_along := _goes_along(unit, units[j])
			if goes_along:
				room = maxf(room, ROOM_ON_THE_WAY)
			if offset.length_squared() >= room * room:
				continue
			# Heavier armor stands its ground: the lighter one makes room.
			if ArmorAbility.kind_of(units[j].data) < ArmorAbility.kind_of(unit.data):
				continue
			if offset.length_squared() < 0.0001:
				offset = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
			if (ArmorAbility.kind_of(unit.data) == ArmorAbility.Kind.LIGHT and unit.mover.is_walking() and not goes_along) or (
				unit.march != null and unit.march == units[j].march and (
					Formation.row_of(unit) != Formation.row_of(units[j])
				)
			):
				# Those who pass each other don't hold each other up, and light ones slip past anybody.
				offset -= unit.mover.facing * offset.dot(unit.mover.facing)
				if offset.length_squared() < 0.0001:
					continue
			push += offset.normalized()
		if unit.march != null and unit.march.queueing.is_waiting(unit):
			# Nobody is pushed into a passage before its turn.
			push -= unit.mover.facing * maxf(push.dot(unit.mover.facing), 0.0)
		if push.length_squared() < 0.0001:
			continue
		var moved := unit.position + push.normalized() * SEPARATION_SPEED * delta
		# Leave the same room to buildings as the navmesh does.
		var margin := push.normalized() * 0.25
		if NavManager.is_open_to(BuildGrid.world_to_cell(moved + margin), unit.travel):
			unit.position = moved


## True if two in light armor walk in about the same direction.
static func _goes_along(one: PlayerUnit, other: PlayerUnit) -> bool:
	return (
		one.mover.is_walking() and other.mover.is_walking()
		and ArmorAbility.kind_of(one.data) == ArmorAbility.Kind.LIGHT
		and ArmorAbility.kind_of(other.data) == ArmorAbility.Kind.LIGHT
		and one.mover.facing.dot(other.mover.facing) > 0.5)


func _on_navmesh_updated() -> void:
	for unit: PlayerUnit in units:
		unit.needs_path = true


func _remove_dead() -> void:
	for i: int in range(units.size() - 1, -1, -1):
		var unit := units[i]
		if not unit.is_alive():
			units.remove_at(i)
			unit.target = null
			unit.prey = null
			unit.assailant = null
			unit.queued = []
			unit.march = null
			if unit.squad != null:
				unit.squad.forget_targets()
			BuildGrid.leave_stand(unit)
			if not unit.stand.is_empty():
				_plan_no_stand(unit)
			if not unit.is_double:
				_show_death(unit)
				unit_lost.emit(unit)


## What is left of the player's units. A double just disappears.
func _show_death(unit: PlayerUnit) -> void:
	var burst := BurstAbility.of(unit.data)
	if unit.blow == null or burst != null:
		unit.blow = Blow.new()
	if burst != null:
		unit.blow.force = 1.0   # it blew itself up
	if unit.squad == null:
		_bleed_out(unit, unit.position, unit.blow)
		deaths.add(
			unit.data, unit.position, unit.mover.facing, unit.pose, unit.blow, unit.flight)
		return
	for member: Squad.Member in unit.squad.members:
		_show_death_of(member, unit)


## All the fluid that was left in one, or in one of a squad.
func _bleed_out(unit: PlayerUnit, at: Vector3, blow: Blow) -> void:
	var lost := 0.0 if unit.squad != null else clampf(1.0 - blow.force, 0.0, 1.0)
	horde_manager.fluids.kill(unit.data, at, unit.data.height, blow, lost)


func _show_death_of(member: Squad.Member, unit: PlayerUnit) -> void:
	var blow := Blow.new(unit.blow.cause, unit.blow.way)
	blow.force = unit.blow.force
	_bleed_out(unit, member.position, blow)
	deaths.add(unit.data, member.position, member.facing, member.pose, blow, member.flight)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _update_meshes(delta: float) -> void:
	for model: PoseModel in _models.values():
		model.begin()
	for unit: PlayerUnit in units:
		var model: PoseModel = _models[unit.data]
		if unit.squad != null:
			for member: Squad.Member in unit.squad.members:
				member.pose = _pose_of_member(member, unit.data, model, delta)
				model.counts[member.pose] += 1
			continue
		unit.pose = _pose_of(unit, model, delta)
		model.counts[unit.pose] += 1
	deaths.count_in(_models)
	for model: PoseModel in _models.values():
		model.make_room()
	deaths.put_in(_models)
	for unit: PlayerUnit in units:
		var harm := clampf(1.0 - unit.hp / unit.max_health(), 0.0, 1.0)
		var pattern := float(unit.get_instance_id() % 7)
		if unit.squad != null:
			for member: Squad.Member in unit.squad.members:
				var spot := unit.shown_at(member.position)
				if wading != null and unit.depth > 0.0 and member.flight == null:
					wading.wade(member, member.position, unit.depth, member.facing, unit.data.radius)
				if member.flight != null:
					(_models[unit.data] as PoseModel).put_flying(
						member.pose, spot, member.flight, member.facing, 1.0, harm, pattern)
					continue
				(_models[unit.data] as PoseModel).put(
					member.pose, spot.x, spot.y, spot.z, member.facing, 1.0, harm, pattern)
			continue
		var at := unit.shown_at(unit.position)
		if wading != null and unit.depth > 0.0 and unit.flight == null:
			wading.wade(unit, unit.position, unit.depth, unit.mover.facing, unit.data.radius)
		if unit.flight != null:
			(_models[unit.data] as PoseModel).put_flying(
				unit.pose, at, unit.flight, unit.mover.facing, 1.0, harm, pattern)
			continue
		(_models[unit.data] as PoseModel).put(
			unit.pose, at.x, at.y, at.z, unit.mover.facing, 1.0, harm, pattern)
	for model: PoseModel in _models.values():
		model.finish()


func _pose_of(unit: PlayerUnit, model: PoseModel, delta: float) -> int:
	var moved := 0.0 if unit.drawn_at == Vector3.INF else unit.position.distance_to(unit.drawn_at)
	unit.drawn_at = unit.position
	unit.work_shown -= delta
	if unit.flight != null:
		return _pose_of_flight(unit.flight, unit.place, model)
	if moved > STANDING_SPEED * delta:
		unit.walked += moved
		return model.pose_of("walk", unit.walked / unit.data.stride)
	if unit.work_shown > 0.0:
		unit.worked += delta / unit.data.work_round
		return model.pose_of("work", unit.worked)
	if unit.weapon_shown != null and not unit.weapon_shown.is_ready():
		return model.pose_of_attack(unit.weapon_shown, unit.place, unit.is_walled)
	return model.pose_of_idle(unit.place, unit.is_walled)


func _pose_of_member(
		member: Squad.Member, data: UnitData, model: PoseModel, delta: float) -> int:
	var moved := (
		0.0 if member.drawn_at == Vector3.INF else member.position.distance_to(member.drawn_at)
	)
	member.drawn_at = member.position
	if member.flight != null:
		return _pose_of_flight(member.flight, member.get_instance_id(), model)
	if moved > STANDING_SPEED * delta:
		member.walked += moved
		return model.pose_of("walk", member.walked / data.stride)
	var who := float(member.get_instance_id() % 7)
	if member.weapon != null and not member.weapon.is_ready():
		return model.pose_of_attack(member.weapon, who)
	return model.pose_of_idle(who)


## Those who fly kick, each at a moment of their own.
static func _pose_of_flight(flight: Flight, who: int, model: PoseModel) -> int:
	if not flight.is_flying():
		return model.pose_of("idle", 0.0)
	return model.pose_of("walk", Time.get_ticks_msec() * 0.001 * HordeManager.KICKS + who % 7 * 0.15)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Give every unit a number.
func number_units(links: SaveLinks) -> void:
	for unit: PlayerUnit in units:
		if unit.is_alive():
			links.add(unit)


## Who lies dead is left out, and so are the small bursts that are about to go off.
func save(links: SaveLinks) -> Dictionary:
	var rows: Array[Dictionary] = []
	for unit: PlayerUnit in units:
		if unit.is_alive():
			rows.append({
				"link": links.number_of(unit), "type": SaveLinks.path_of(unit.data),
				"is_double": unit.is_double, "state": unit.save(links),
			})
	return {"units": rows, "shared": links.shared.map(func(what: Object) -> Dictionary:
		if what is DigInPlan.Camp:
			return {"camp": what.center}
		var march := what as Formation.March
		return {
			"march": links.numbered(march.rows), "together": Travel.save_together(march.together),
		})}


## Put everybody on the map who was there. Call restore once the natives and buildings are
## there too.
func bring_back(saved: Dictionary, links: SaveLinks) -> void:
	for row: Dictionary in saved["units"]:
		var data := SaveLinks.data_at(row["type"]) as UnitData
		_get_ready_for(data)
		var unit := _make_double(data) if row["is_double"] else PlayerUnit.new(data)
		units.append(unit)
		links.set_number(unit, row["link"])


func restore(saved: Dictionary, links: SaveLinks) -> void:
	for row: Dictionary in saved["shared"]:
		if row.has("camp"):
			var camp := DigInPlan.Camp.new()
			camp.center = row["camp"]
			links.shared.append(camp)
		else:
			var march := Formation.March.new()
			march.rows = links.with_things(row["march"])
			march.together = Travel.restore_together(row.get("together", {}))
			links.shared.append(march)
	for i: int in range(units.size()):
		units[i].restore(saved["units"][i]["state"], links)
	stands_planned.emit()


## Draw everybody now, for a game that is loaded while time stands still.
func show_all() -> void:
	_update_meshes(0.0)
