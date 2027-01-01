## Barriers — keeps the player's large units out of each other while one of them is firm: it
## fights, holds its position or is dug in. Large is whoever is wider than a cell. Whoever walks
## gives way to those who fight, and looks for a way around them. On their way and past those who
## only stand around they get through each other, or a group would hold itself up. Two who stand
## are kept apart too. Everybody else always passes their feet.
## UnitManager has one, and asks it for paths around those who stand.
class_name Barriers
extends RefCounted

## How fast somebody gets out of another one at most, in cells per second. It must be faster than
## anybody walks, or they could walk into each other.
const GETS_OUT: float = 12.0
## The same for those who are deep inside each other when a fight begins, so that nobody jumps.
const EASES_OUT: float = 4.0
## How fast those who walk spread to the side where there is room, to be apart before a fight.
const SPREADS: float = 1.5
## To see whether they can still go straight on after that, they look this far ahead.
const LOOKS_AHEAD: float = 2.0
## Out of others in so many rounds a tick, because one can be pushed into the next.
const ROUNDS: int = 3
## Whoever is further from touching than this can't get there in one tick.
const CLOSE: float = 1.0
const STEPS_BACK: int = 8
## What a way leaves out around those who stand is this much smaller than the room of both, so
## that whoever touches one isn't inside.
const TOUCHES: float = 0.2
## A way around others may end this much further from the goal. Otherwise it waits behind them.
const FURTHER_OFF: float = 1.0
## Nor may it be longer than so many times the direct one and this many cells.
const LONGER: float = 3.0
const LONGER_BY: float = 20.0
## Side step around somebody right in front, as a share of the speed.
const SIDE_STEP: float = 0.7
## After so many seconds behind somebody it looks for another way, and again as often.
const LOOKS_AGAIN: float = 1.0
## Whoever gets no further than this share of a step is behind somebody.
const STALLED: float = 0.3
## Once it gets on, it forgets how long it waited this much slower, because a crowd jostles.
const FORGETS: float = 0.3
## After so many it stays where it is, if it is this close to where it was sent, and after more
## seconds also further away.
const SETTLES_AFTER: float = 4.0
const SETTLES_WITHIN: float = 4.0
const SETTLES_LATE_AFTER: float = 15.0
const SETTLES_LATE_WITHIN: float = 12.0
## So close to where it was sent it no longer gives way.
const ARRIVES: float = 0.5
## Somebody is in front if this much of a step would go towards it.
const AHEAD: float = 0.3

## Whoever is caught inside others for so long, by more than this share of their room, walks out
## of them, and is still held up by others.
const CAUGHT_AFTER: float = 1.0
const CAUGHT: float = 0.1

enum Rank {WALKS, STANDS, FIXED}


class Wait:
	var seconds: float = 0.0
	var looks_in: float = LOOKS_AGAIN
	var is_blocked: bool = false
	## The one in front that stands or fights, or null, and if somebody in front walks.
	var behind: PlayerUnit = null
	var is_behind_walker: bool = false


var _large: Array[PlayerUnit] = []
var _ranks: Array[Rank] = []
## Whom no other large one gets through, 1 or 0 for each in _large.
var _firm: PackedByteArray = PackedByteArray()
## Those close enough to touch in this tick, as places in _large.
var _pairs: Array[Vector2i] = []
## The same of those who may get through each other.
var _passing: Array[Vector2i] = []
## Where they were after the last tick.
var _before: Dictionary = {}   # PlayerUnit -> Vector3
var _waits: Dictionary = {}   # PlayerUnit -> Wait
## Those who stand, fight or go for an enemy deep inside others, and get apart. They may push others on.
var _parting: Dictionary = {}   # PlayerUnit -> true
## Who gets out of those it is caught in, and how long somebody has been inside another one.
var _gets_out: Dictionary = {}   # PlayerUnit -> true
var _caught: Dictionary = {}   # PlayerUnit -> seconds


static func is_large(unit: PlayerUnit) -> bool:
	return unit.width() > 1 and unit.squad == null


## Where those are whom a unit has to go around, and in y how close to them its middle can't be.
func around(unit: PlayerUnit) -> PackedVector3Array:
	var result := PackedVector3Array()
	if not is_large(unit):
		return result
	for i: int in range(_large.size()):
		var other := _large[i]
		if other != unit and other.is_alive() and _firm[i] == 1 and _ranks[i] != Rank.WALKS:
			result.append(Vector3(other.position.x, _room(unit, other) - TOUCHES, other.position.z))
	return result


## Move everybody out of each other. fights says whether a unit hits its enemy from where it is.
func keep_apart(units: Array[PlayerUnit], fights: Callable, delta: float) -> void:
	_large.clear()
	_ranks.clear()
	_firm.clear()
	for unit: PlayerUnit in units:
		if is_large(unit) and unit.is_alive() and unit.flight == null and unit.ride == null:
			_large.append(unit)
			_ranks.append(_rank_of(unit, fights))
			_firm.append(1 if _is_firm(unit, _ranks[-1]) else 0)
	for wait: Wait in _waits.values():
		wait.is_blocked = false
		wait.behind = null
		wait.is_behind_walker = false
	_find_pairs()
	_parting.clear()
	_spread(delta)
	for step: int in range(ROUNDS):
		for pair: Vector2i in _pairs:
			_part(pair.x, pair.y, delta, step == 0)
	# Whoever steps back may be in somebody who came after it. Walkers squeeze past each other for
	# a moment then, or nobody would get on in a crowd. Those who fight or stand never give in.
	for step: int in range(STEPS_BACK):
		var is_done := true
		for pair: Vector2i in _pairs:
			if step == 0 or _ranks[pair.x] != Rank.WALKS or _ranks[pair.y] != Rank.WALKS:
				is_done = not _step_back(pair.x, pair.y) and is_done
		if is_done:
			break
	_find_caught(delta)
	# Wedged between two, nobody is right in front.
	for unit: PlayerUnit in _waits:
		var wait: Wait = _waits[unit]
		if (wait.behind != null or wait.is_behind_walker) and _before.has(unit) and (
			_flat(unit.position, _before[unit]) < unit.mover.speed_now() * delta * STALLED
		):
			wait.is_blocked = true
	_before.clear()
	for unit: PlayerUnit in _large:
		_before[unit] = unit.position
	for unit: PlayerUnit in _waits.keys():
		_wait(unit, _waits[unit], delta)


## Those who may get through each other still spread out. Only to the side, so that nobody holds
## anybody up.
func _spread(delta: float) -> void:
	var turns: Dictionary = {}   # place in _large -> to which side, and how much
	for pair: Vector2i in _passing:
		var one := _large[pair.x]
		var other := _large[pair.y]
		var offset := one.position - other.position
		offset.y = 0.0
		if offset.length_squared() >= _room(one, other) * _room(one, other):
			continue
		for i: int in [pair.x, pair.y]:
			if _ranks[i] != Rank.WALKS:
				continue
			var away := offset if i == pair.x else -offset
			var turn := away.dot(_large[i].mover.facing.cross(Vector3.UP))
			# Right behind each other, each goes to another side.
			if absf(turn) < 0.05:
				turn = 1.0 if i == pair.x else -1.0
			turns[i] = turns.get(i, 0.0) + signf(turn)
	for i: int in turns:
		var mover := _large[i].mover
		if turns[i] == 0.0 or mover.next_spot() == Vector3.INF:
			continue
		var step := mover.facing.cross(Vector3.UP) * signf(turns[i]) * SPREADS * delta
		# Not behind a corner that it was going around.
		var from := _large[i].position + step
		if NavManager.is_open_line(
			from, from.move_toward(mover.next_spot(), LOOKS_AHEAD), _large[i].travel
		):
			_shift(_large[i], step)


## Between walls there may be no room to get out of the way. Then whoever gives way doesn't take
## its last step. Returns false if nobody had to.
func _step_back(i: int, j: int) -> bool:
	var one := _large[i]
	var other := _large[j]
	if _parting.has(one) and _parting.has(other) or (
		_ranks[i] != Rank.WALKS and _ranks[j] != Rank.WALKS
		and (_parting.has(one) or _parting.has(other))
	):
		return false
	if not _is_deeper(one, other) or _is_getting_out(one, other):
		return false
	var share := _share_of(i, j)
	if share > 0.0:
		one.position = _before[one]
	if share < 1.0:
		other.position = _before[other]
	if _is_deeper(one, other) and (_ranks[i] != Rank.WALKS or _ranks[j] != Rank.WALKS):
		one.position = _before[one]
		other.position = _before[other]
	return true


## True if two are inside each other, and further than before.
func _is_deeper(one: PlayerUnit, other: PlayerUnit) -> bool:
	if not (_before.has(one) and _before.has(other)):
		return false
	var distance := _flat(one.position, other.position)
	return distance < _room(one, other) - 0.01 and (
		distance < _flat(_before[one], _before[other]) - 0.001)


## Count for how long those on the way have been inside somebody.
func _find_caught(delta: float) -> void:
	var caught: Dictionary = {}
	for pair: Vector2i in _pairs:
		var one := _large[pair.x]
		var other := _large[pair.y]
		if _flat(one.position, other.position) >= _room(one, other) * (1.0 - CAUGHT):
			continue
		for i: int in [pair.x, pair.y]:
			# Whoever goes for an enemy is pushed out instead, or it would stay in there.
			if _ranks[i] == Rank.WALKS and _large[i].target == null:
				caught[_large[i]] = _caught.get(_large[i], 0.0) + delta
	_caught = caught
	for unit: PlayerUnit in _gets_out.keys():
		if not caught.has(unit):
			_gets_out.erase(unit)
	for unit: PlayerUnit in caught:
		if caught[unit] > CAUGHT_AFTER:
			_gets_out[unit] = true


## True for two who were inside each other already, of whom one is on its way out.
func _is_getting_out(one: PlayerUnit, other: PlayerUnit) -> bool:
	return (_gets_out.has(one) or _gets_out.has(other)) and (
		_before.has(one) and _before.has(other)
		and _flat(_before[one], _before[other]) < _room(one, other) * (1.0 - CAUGHT * 0.5))


static func _flat(one: Vector3, other: Vector3) -> float:
	return Vector2(one.x - other.x, one.z - other.z).length()


## How much of the way out of each other the first of two takes.
func _share_of(i: int, j: int) -> float:
	if _parting.has(_large[i]) and _parting.has(_large[j]) and not (
		_is_rooted(_large[i]) or _is_rooted(_large[j])
	):
		return 0.5   # or one between several others could never get out
	if _ranks[i] != _ranks[j]:
		return 1.0 if _ranks[i] < _ranks[j] else 0.0
	var one := _large[i]
	var other := _large[j]
	if _ranks[i] != Rank.WALKS or _is_meeting(one, other):
		return 0.5
	# Whoever has less left goes first, always the same one, or nobody would get into a gap.
	var left := one.mover.distance_left(one.position)
	return 1.0 if left > other.mover.distance_left(other.position) else 0.0


## True if they are on their way to opposite sides. In front of a gap, those who go the same way
## can face each other too.
static func _is_meeting(one: PlayerUnit, other: PlayerUnit) -> bool:
	var way := (one.mover.goal() - one.position).normalized()
	return way.dot((other.mover.goal() - other.position).normalized()) < -0.3


func _find_pairs() -> void:
	_pairs.clear()
	_passing.clear()
	for i: int in range(_large.size()):
		for j: int in range(i + 1, _large.size()):
			if _flat(_large[i].position, _large[j].position) < _room(_large[i], _large[j]) + CLOSE:
				(_passing if _passes(i, j) else _pairs).append(Vector2i(i, j))


## True if two get through each other: one of them is on its way, and neither is firm. Two who are
## at their places are left alone as well. Those were planned side by side, and are a little
## narrower than the widest units.
func _passes(i: int, j: int) -> bool:
	return _firm[i] == 0 and _firm[j] == 0 and (
		_ranks[i] == Rank.WALKS or _ranks[j] == Rank.WALKS
		or _is_at_post(_large[i]) and _is_at_post(_large[j]))


static func _is_at_post(unit: PlayerUnit) -> bool:
	return unit.position.distance_to(unit.post) < ARRIVES


## True for somebody who fights, or is about to, and who holds its position or is dug in.
static func _is_firm(unit: PlayerUnit, rank: Rank) -> bool:
	if unit.is_winding_up() or unit.is_dug_in() or unit.order == PlayerUnit.Order.HOLD:
		return true
	return unit.target != null and (
		rank != Rank.WALKS
		or unit.distance_to(unit.target.drawn_position()) <= UnitManager.CHARGES_FROM)


## True for somebody who never leaves its spot for others.
static func _is_rooted(unit: PlayerUnit) -> bool:
	return (
		BuildGrid.has_stand(unit) or unit.is_dug_in() or unit.order == PlayerUnit.Order.HOLD
		or not unit.mover.can_move())


static func _rank_of(unit: PlayerUnit, fights: Callable) -> Rank:
	if unit.is_winding_up() or _is_rooted(unit):
		return Rank.FIXED
	if not unit.mover.is_walking() or unit.target != null and fights.call(unit, unit.target):
		return Rank.STANDS
	if unit.target == null and _is_at_post(unit):
		return Rank.STANDS
	return Rank.WALKS


static func _room(one: PlayerUnit, other: PlayerUnit) -> float:
	return one.data.radius + other.data.radius


func _part(i: int, j: int, delta: float, is_first: bool) -> void:
	var one := _large[i]
	var other := _large[j]
	var offset := one.position - other.position
	offset.y = 0.0
	var distance := offset.length()
	var room := _room(one, other)
	if distance >= room:
		return
	if _is_getting_out(one, other):
		return
	var away := offset / distance if distance > 0.01 else Vector3.RIGHT.rotated(
		Vector3.UP, one.place * 2.4)
	var one_ahead := -one.mover.facing.dot(away)   # how much it walks towards the other
	var other_ahead := other.mover.facing.dot(away)
	var is_deep := distance < room * (1.0 - CAUGHT)
	if is_deep and (_ranks[i] != Rank.WALKS or one.target != null) and (
		_ranks[j] != Rank.WALKS or other.target != null
	):
		_parting[one] = true
		_parting[other] = true
	if _ranks[i] == Rank.FIXED and _ranks[j] == Rank.FIXED:
		if not _is_rooted(one) and not _is_rooted(other):
			# Both strike, and were in each other when that began.
			var by := away * minf(room - distance, EASES_OUT * delta) * 0.5
			_shift(one, by)
			_shift(other, -by)
		return
	var share := _share_of(i, j)
	if is_first and one_ahead > 0.0 and share > 0.0:
		_note(one, other, i, j)
	if is_first and other_ahead > 0.0 and share < 1.0:
		_note(other, one, j, i)
	if is_first and _ranks[i] == Rank.WALKS and one_ahead > AHEAD and share > 0.0:
		_go_around(one, away, delta)
	if is_first and _ranks[j] == Rank.WALKS and other_ahead > AHEAD and share < 1.0:
		_go_around(other, -away, delta)
	var gap := minf(room - distance, (EASES_OUT if is_deep else GETS_OUT) * delta)
	var one_moved := _shift(one, away * gap * share)
	var other_moved := _shift(other, -away * gap * (1.0 - share))
	# With something behind it, the other one has to, unless that never moves.
	if not one_moved and _ranks[j] != Rank.FIXED:
		_shift(other, -away * gap * share)
	if not other_moved and _ranks[i] != Rank.FIXED:
		_shift(one, away * gap * (1.0 - share))


## Remember who is in front of one that walks.
func _note(unit: PlayerUnit, other: PlayerUnit, i: int, j: int) -> void:
	if _ranks[i] != Rank.WALKS:
		return
	if not _waits.has(unit):
		_waits[unit] = Wait.new()
	if _ranks[j] == Rank.WALKS:
		_waits[unit].is_behind_walker = true
	else:
		_waits[unit].behind = other


## Somebody is in front of it: a step to the side, to the one it already goes to more. Two who
## meet both go to their own right.
func _go_around(unit: PlayerUnit, away: Vector3, delta: float) -> void:
	_waits[unit].is_blocked = true
	var side := away.cross(Vector3.UP)
	if side.dot(unit.mover.facing) < -0.2:
		side = -side
	var step := side * unit.mover.speed_now() * SIDE_STEP * delta
	if not _shift(unit, step):
		_shift(unit, -step)


## Returns false if there is no room there, or it would get into somebody who stands.
func _shift(unit: PlayerUnit, by: Vector3) -> bool:
	if by.length_squared() < 0.0000001:
		return true
	var next := unit.position + by
	if not NavManager.is_open_line(next, next, unit.travel):
		return false
	var me := _large.find(unit)
	for i: int in range(_large.size()):
		var other := _large[i]
		if i == me or _ranks[i] == Rank.WALKS or _passes(me, i):
			continue
		if _parting.has(unit) and not _is_rooted(other):
			continue
		var distance := _flat(next, other.position)
		if distance < _room(unit, other) - 0.01 and distance < _flat(unit.position, other.position):
			return false
	unit.position = next
	return true


func _wait(unit: PlayerUnit, wait: Wait, delta: float) -> void:
	if not is_instance_valid(unit) or not unit.is_alive() or not unit.mover.is_walking():
		_waits.erase(unit)
		return
	if not wait.is_blocked:
		wait.seconds -= delta * FORGETS
		if wait.seconds <= 0.0:
			_waits.erase(unit)
		return
	wait.seconds += delta
	wait.looks_in -= delta
	if unit.target != null:
		return   # it looks for a way to its enemy all the time
	var off := unit.position.distance_to(unit.post)
	var is_late := wait.seconds > SETTLES_LATE_AFTER
	if not unit.has_task and (
		wait.behind != null and wait.seconds > SETTLES_AFTER and off < SETTLES_WITHIN
		or is_late and off < (SETTLES_WITHIN if wait.behind == null else SETTLES_LATE_WITHIN)
	):
		unit.mover.follow(PackedVector3Array())
		_waits.erase(unit)
	elif wait.looks_in <= 0.0:
		wait.looks_in = LOOKS_AGAIN
		unit.needs_path = true
