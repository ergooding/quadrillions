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
	var is_inside: bool = false


## How fast those in a queue may go. Whoever isn't in here isn't in one.
var paces: Dictionary = {}   # member -> speed
## Who is in a passage now, where there is no room to step aside.
var inside: Dictionary = {}   # member -> true
var _widths: Dictionary = {}   # cell -> how many cells wide it is there, up to NARROW + 1


func clear() -> void:
	paces.clear()
	inside.clear()
	_widths.clear()   # walls come and go


## Line up those who go along together, if a passage is close to any of them.
func line_up(walkers: Array[Walker]) -> void:
	var queue: Array[Walker] = []
	var narrowest := NARROW + 1
	var last_inside := -INF
	for walker: Walker in walkers:
		if walker.who is PlayerUnit and walker.who.target != null:
			continue   # it fights
		var at: Vector3 = walker.who.position
		if walker.mover.distance_left(at) <= ARRIVES:
			continue
		queue.append(walker)
		walker.is_inside = _width_at(at) <= NARROW
		if walker.is_inside:
			inside[walker.who] = true
			last_inside = maxf(last_inside, walker.left)
		for spot: Vector3 in walker.mover.spots_ahead(at, LOOKS_AHEAD, LOOK_STEP):
			narrowest = mini(narrowest, _width_at(spot))
	if narrowest > NARROW or queue.size() < 2:
		return
	# Whoever is in it, or through it, can't be passed any more. All others go by their rows.
	var place_of := func(walker: Walker) -> int:
		return -1 if walker.left <= last_inside else walker.row
	queue.sort_custom(func(a: Walker, b: Walker) -> bool:
		var place: int = place_of.call(a)
		var other: int = place_of.call(b)
		return place < other if place != other else a.left < b.left)
	var pace := INF
	for walker: Walker in queue:
		pace = minf(pace, walker.speed)
	paces[queue[0].who] = pace
	for i: int in range(1, queue.size()):
		var before := queue[i - 1]
		var room := (_length_of(before.who) + _half_of(before.who) + _half_of(queue[i].who) + MARGIN) / narrowest
		var too_far := queue[i].left - before.left - room
		paces[queue[i].who] = clampf(pace + too_far * CATCHES_UP, 0.0, queue[i].speed)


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
		_widths[cell] = Shelter.width_at(cell, NARROW)
	return _widths[cell]
