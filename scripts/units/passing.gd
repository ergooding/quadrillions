## Passing — lets those of a group who belong in front through those who belong behind them,
## after a turn for example. Whoever wants to pass goes where there is most room, and whoever is
## in its way steps aside. A Formation.March has one. It only says who should go how fast to the
## side: UnitManager moves them, where the ground allows it.
class_name Passing
extends RefCounted

## So far ahead somebody looks for a way through, and so far ahead of it others make room.
const LOOKS_AHEAD: float = 6.0
const MAKES_ROOM: float = 6.0
## Room to leave between two who pass each other.
const MARGIN: float = 0.15
## Lanes to choose from, on both sides, and how far apart they are.
const LANES: int = 6
const LANE: float = 0.75
## So close to where it is going, nobody steps aside any more.
const ARRIVES: float = 2.5
## Whoever is further to the side than this, or whose column is further ahead, doesn't matter.
const WIDEST: float = 5.5
const LONGEST: float = 4.0
## What a lane costs: each step to the side, leaving the one it is in, and sharing it with
## another who passes.
const COST_OF_STEP: float = 0.06
const COST_OF_CHANGE: float = 0.2
const COST_OF_SHARING: float = 0.7
## Side steps take so many seconds, but are no faster than this share of the speed. It must stay
## below 1, or somebody could circle a spot for ever instead of getting there.
const TAKES: float = 0.4
const FASTEST: float = 0.6
## How much those who pass prefer one side over the other, if somebody is right in front.
const IN_FRONT: float = 0.05


## Somebody on the way, as those see it who go the same way.
class Body:
	var who: Variant
	var row: int
	var at: Vector3
	var way: Vector3
	var speed: float
	## How far it still has to go.
	var left: float
	## Half of its width.
	var half: float
	var spots: PackedVector3Array
	var travel: Travel = null
	## How far behind its spot it ends: a squad on its way is a column.
	var length: float = 0.0
	## How far to the side it wants to go.
	var side: float = 0.0


## Who has somebody ahead who belongs behind.
var passing: Dictionary = {}    # member -> true
var _bodies: Dictionary = {}    # member -> Body, everybody as they were at the last look
var _passers: Array[Body] = []
## Where those are on average who have to make room.
var _middle: Vector3 = Vector3.ZERO
var _asides: Dictionary = {}    # member -> Vector3, how fast to the side
var _lanes: Dictionary = {}     # member -> side it chose last


## How fast somebody is to go to the side now.
func aside(member: Variant) -> Vector3:
	return _asides.get(member, Vector3.ZERO)


## Look at everybody again. bodies are those who are walking, and those who stand there already,
## with a speed of 0. late says who of them is not yet as far ahead as it belongs.
func update(bodies: Array[Body], late: Dictionary) -> void:
	passing = late
	_bodies = {}
	_passers = []
	if late.is_empty():
		_asides = {}
		_lanes = {}
		return
	_middle = Vector3.ZERO
	for body: Body in bodies:
		_bodies[body.who] = body
		if not late.has(body.who):
			_middle += body.at / (bodies.size() - late.size())
		if late.has(body.who):
			body.length = -_reach_of(body, body.at, body.way).x
			body.side = _lanes.get(body.who, 0.0)
			_passers.append(body)


## Let one of them choose where to go now. Each does so when it looks around, so that a big
## group doesn't do it all in one frame. In a passage there is no room to step aside.
func choose(member: Variant, in_passage: bool = false) -> void:
	var body: Body = _bodies.get(member)
	_asides.erase(member)
	if body == null or in_passage or body.left <= ARRIVES:
		return
	var side := 0.0
	if passing.has(member):
		side = _best_lane(body)
		body.side = side
		_lanes[member] = side
	else:
		side = _room_to_make(body)
	if side != 0.0:
		var speed := body.speed * FASTEST
		_asides[member] = _right_of(body.way) * clampf(side / TAKES, -speed, speed)


static func _right_of(way: Vector3) -> Vector3:
	return Vector3(-way.z, 0.0, way.x)


## True if one who passes has another one in its way, no further ahead than so far.
static func _is_in_way(passer: Body, other: Body, ahead: float) -> bool:
	if other.row <= passer.row:
		return false
	var offset := other.at - passer.at
	var far := offset.dot(passer.way)
	if far < -passer.length - other.half or far > ahead + LONGEST:
		return false
	if absf(offset.dot(_right_of(passer.way))) > WIDEST:
		return false
	# Those who stand are in the way, whichever way they look.
	if other.speed > 0.0 and other.way.dot(passer.way) < 0.3:
		return false
	var reach := _reach_of(other, passer.at, passer.way)
	return reach.y > -passer.length and reach.x < ahead


## How far ahead of a spot somebody begins and ends.
static func _reach_of(body: Body, at: Vector3, way: Vector3) -> Vector2:
	var result := Vector2(INF, -INF)
	for spot: Vector3 in body.spots:
		var far := (spot - at).dot(way)
		result.x = minf(result.x, far - body.half)
		result.y = maxf(result.y, far + body.half)
	return result


## How far to the side somebody goes to get past the others.
func _best_lane(body: Body) -> float:
	var in_way: Array[Body] = []
	for other: Body in _bodies.values():
		if _is_in_way(body, other, LOOKS_AHEAD):
			in_way.append(other)
	if in_way.is_empty():
		return 0.0
	var right := _right_of(body.way)
	# [how far to the side, room that it needs, what it counts] of all that matter
	var things: Array[Vector3] = []
	for other: Body in in_way:
		for spot: Vector3 in other.spots:
			var far := (spot - body.at).dot(body.way)
			if far > -body.length and far < LOOKS_AHEAD:
				things.append(Vector3(
					(spot - body.at).dot(right), body.half + other.half + MARGIN,
					(1.0 - absf(far) / LOOKS_AHEAD * 0.7) / other.spots.size()))
	for other: Body in _passers:
		var offset := other.at - body.at
		if other != body and absf(offset.dot(body.way)) < body.half + other.half:
			things.append(Vector3(
				offset.dot(right) + other.side,
				body.half + other.half, COST_OF_SHARING))
	# What each lane costs, from left to right.
	var costs := PackedFloat32Array()
	costs.resize(LANES * 2 + 1)
	var before: float = _lanes.get(body.who, 0.0)
	for i: int in range(costs.size()):
		var side := (i - LANES) * LANE
		costs[i] = absf(side) * COST_OF_STEP + (COST_OF_CHANGE if before * side < 0.0 else 0.0)
	for thing: Vector3 in things:
		var from := maxi(ceili((thing.x - thing.y) / LANE) + LANES, 0)
		var to := mini(floori((thing.x + thing.y) / LANE) + LANES, costs.size() - 1)
		for i: int in range(from, to + 1):
			costs[i] += (1.0 - absf(thing.x - (i - LANES) * LANE) / thing.y) * thing.z
	# The cheapest that is on open ground. Straight on always is.
	while true:
		var best := LANES
		for i: int in range(costs.size()):
			if costs[i] < costs[best]:
				best = i
		var side := (best - LANES) * LANE
		if best == LANES or NavManager.is_open_line(
			body.at, body.at + right * side + body.way * 0.5, body.travel
		):
			return side
		costs[best] = INF
	return 0.0


## How far to the side somebody goes to let others pass.
func _room_to_make(body: Body) -> float:
	var result := 0.0
	for passer: Body in _passers:
		if not _is_in_way(passer, body, MAKES_ROOM):
			continue
		var right := _right_of(passer.way)
		var beside := _beside(passer, body, right)
		var room := passer.half + body.half + MARGIN - absf(beside)
		if room <= 0.0:
			continue
		if absf(beside) < IN_FRONT:
			# Away from the others who are in the way there.
			beside = (body.at - _middle).dot(right)
			if absf(beside) < IN_FRONT:
				beside = 1.0
		# In its own directions, which can differ a little.
		var step := room * signf(beside) * signf(right.dot(_right_of(body.way)))
		# Of several who pass on the same side, the one that needs most room counts.
		if step * result > 0.0:
			result = step if absf(step) > absf(result) else result
		else:
			result += step
	return result


## How far to the side of the lane of somebody who passes another one is, where they are closest:
## beside the column that comes along, or the lane that it is going to take.
func _beside(passer: Body, other: Body, right: Vector3) -> float:
	var closest := INF
	for spot: Vector3 in other.spots:
		var far := (spot - passer.at).dot(passer.way)
		var off := (spot - passer.at).dot(right)
		var beside := INF
		if far > 0.0:
			beside = off - passer.side
		else:
			for mine: Vector3 in passer.spots:
				if absf((spot - mine).dot(passer.way)) < passer.half + other.half:
					var apart := (spot - mine).dot(right)
					beside = apart if absf(apart) < absf(beside) else beside
		if absf(beside) < absf(closest):
			closest = beside
	return closest
