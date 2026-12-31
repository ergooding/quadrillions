## Queueing — gets a group through a passage that is too narrow for it: one after the other, in the
## order they stand in, with room between them. Nobody can pass anybody in there, so they line up
## before it: whoever is too far ahead waits until those before it in the order have gone by. A
## Formation.March has one, and asks it for everybody who goes along together.
class_name Queueing
extends RefCounted

## So many cells wide at most is too narrow to go side by side as they like.
const NARROW: int = 2
## They begin to line up so far before a passage, in cells.
const LOOKS_AHEAD: float = 9.0
const LOOK_STEP: float = 0.7
## Room to leave to the one in front, besides both bodies.
const MARGIN: float = 0.12
## For every cell that somebody is too far behind the one in front, it goes this much faster, and
## slower if it is too close.
const CATCHES_UP: float = 2.5
## So close to its own place, everybody goes there as they like.
const ARRIVES: float = 3.0


## Somebody on the way.
class Walker:
	var who: Variant
	var row: int
	## How far it still has to go to where the whole group is going.
	var left: float
	var speed: float
	var mover: Mover
	## Where it will be soon.
	var ahead: PackedVector3Array
	var is_inside: bool = false
	## In a passage, or about to be.
	var is_close: bool = false
	## Those with a lower one go first.
	var turn: int


## Nobody waits any longer for one that could go on, but got no closer in so many looks.
const GIVES_UP: int = 30
const CLOSER: float = 0.5
## Somebody this slow waits for its turn.
const WAITS: float = 1.0
## Whoever is this far into a passage can't be passed any more.
const IS_IN: float = 1.0


## How fast those in a queue may go. Whoever isn't in here isn't in one.
var paces: Dictionary = {}   # member -> speed
## Who is in a passage now, where there is no room to step aside.
var inside: Dictionary = {}   # member -> true
## How far those who may go on have got.
var _progress: Dictionary = {}   # member -> [how far it still had to go, looks since then]
var _widths: Dictionary = {}   # cell -> how many cells wide it is there, up to NARROW + 1


func clear() -> void:
	for member: Variant in _progress.keys():
		if not is_instance_valid(member) or not paces.has(member) or paces[member] < WAITS:
			if not _is_given_up(member):
				_progress.erase(member)   # it waits, or isn't in a queue
	paces.clear()
	inside.clear()
	_widths.clear()   # walls come and go


## True if somebody waits for others to go by, before a passage.
func is_waiting(member: Variant) -> bool:
	return paces.get(member, INF) < WAITS and not inside.has(member)


## Line up those who go along together, if a passage is close to any of them.
func line_up(walkers: Array[Walker]) -> void:
	var queue: Array[Walker] = []
	var narrowest := NARROW + 1
	var front := INF   # how far the first one at a passage still has to go
	for walker: Walker in walkers:
		if walker.who is PlayerUnit and walker.who.target != null:
			continue   # it fights
		if walker.mover.lift != null:
			continue   # Elevators says when it goes on
		var at: Vector3 = walker.who.position
		if walker.mover.distance_left(at) <= ARRIVES:
			continue
		if _is_stuck(walker):
			continue
		queue.append(walker)
		walker.is_inside = _width_at(at) <= NARROW and (
			_width_at(at - walker.mover.facing * IS_IN) <= NARROW)
		if walker.is_inside:
			inside[walker.who] = true
		walker.ahead = walker.mover.spots_ahead(at, LOOKS_AHEAD, LOOK_STEP)
		var width := NARROW + 1
		for spot: Vector3 in walker.ahead:
			width = mini(width, _width_at(spot))
		walker.is_close = walker.is_inside or width <= NARROW
		if walker.is_close:
			front = minf(front, walker.left)
		narrowest = mini(narrowest, width)
	if narrowest > NARROW or queue.size() < 2:
		return
	_find_turns(queue, front)
	queue.sort_custom(func(a: Walker, b: Walker) -> bool:
		return a.turn < b.turn if a.turn != b.turn else a.left < b.left)
	var pace := INF
	for walker: Walker in queue:
		pace = minf(pace, walker.speed)
	paces[queue[0].who] = pace
	var last: Walker = queue[0]   # of all before it, the one furthest behind
	for i: int in range(1, queue.size()):
		var walker := queue[i]
		var before: Walker = last
		if walker.is_inside:
			# Nobody can get past it from behind, so it doesn't wait for them.
			before = null
			for j: int in range(i):
				if queue[j].left < walker.left and (before == null or queue[j].left > before.left):
					before = queue[j]
		if walker.left > last.left:
			last = walker
		if before == null:
			paces[walker.who] = pace
			continue
		var room := maxf(
			_half_of(before.who) + _half_of(walker.who) + MARGIN, UnitManager.ROOM_ON_THE_WAY)
		var too_far := walker.left - before.left - (_length_of(before.who) + room) / narrowest
		paces[walker.who] = clampf(pace + too_far * CATCHES_UP, 0.0, walker.speed)


func _is_given_up(member: Variant) -> bool:
	return is_instance_valid(member) and _progress[member][1] >= GIVES_UP


func _is_stuck(walker: Walker) -> bool:
	if not _progress.has(walker.who) or _progress[walker.who][0] - walker.left > CLOSER:
		_progress[walker.who] = [walker.left, 0]
	_progress[walker.who][1] += 1
	return _progress[walker.who][1] >= GIVES_UP


## Whose turn it is, by their rows. Whoever is through already goes on, and whoever is in the way
## of others in a passage goes when it is their turn, or they would wait for each other forever.
func _find_turns(queue: Array[Walker], front: float) -> void:
	queue.sort_custom(func(a: Walker, b: Walker) -> bool: return a.left > b.left)
	var wanted: Dictionary = {}   # cell -> the first turn of those who are about to go there
	for walker: Walker in queue:
		walker.turn = walker.row
		if not walker.is_close and walker.left < front:
			walker.turn = -1
		elif walker.is_inside:
			var cell := BuildGrid.world_to_cell(walker.who.position)
			walker.turn = mini(walker.turn, wanted.get(cell, walker.turn))
		for spot: Vector3 in walker.ahead:
			var cell := BuildGrid.world_to_cell(spot)
			wanted[cell] = mini(wanted.get(cell, walker.turn), walker.turn)


static func _half_of(who: Variant) -> float:
	if who is PlayerUnit:
		return who.data.radius if who.width() <= 1 else who.width() * 0.5
	var footprint: Vector2i = who.get_meta("building_data").footprint
	return maxi(footprint.x, footprint.y) * 0.5


## How far behind its spot it ends: a squad on its way is a column.
static func _length_of(who: Variant) -> float:
	var result := 0.0
	if who is PlayerUnit and who.squad != null:
		for spot: Vector3 in who.bodies():
			result = maxf(result, spot.distance_to(who.position))
	return result


func _width_at(at: Vector3) -> int:
	var cell := BuildGrid.world_to_cell(at)
	if not _widths.has(cell):
		_widths[cell] = Shelter.width_at(cell, NARROW, true)
	return _widths[cell]
