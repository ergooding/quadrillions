## FlowField — the map as a drain with the Town Hall at the bottom. Every cell has a
## height: how long it takes to get to the Town Hall from there. Everything runs
## downhill, so there are no dead ends, and one field serves a whole swarm.
##
## Heights spread from the Town Hall like a wave front (the eikonal equation), which
## gives smooth directions instead of the eight of a grid. The front only passes
## between cells that share a side, so buildings that touch at a corner are closed
## and gaps of one cell are open. Climbing takes longer, and nothing crosses cliffs
## and lakes.
##
## Other buildings are drains as well, but higher ones (FlowLayout.targets): bodies go for those
## that are much closer than the Town Hall.
##
## Where there is no open way to the Town Hall, a second set of heights leads through buildings, and
## the way through is the one that is weakest.
##
## Where more enemies are expected than a gap has room for, a part of them takes another way:
## see _plan_detour. That follows from the size of the wave, not from who happens to be in
## the gap, so that the preview can show it.
##
## Large types need more room. Where buildings leave a gap narrower than they need, it is closed to
## them: they take a wider way, or break a building beside the gap if there is none. Where cliffs
## and trees make it narrow, everybody fits. Those who only like more room count a narrow cell as
## a longer way.
##
## Movement is here too: move for the swarm and follow for the route preview run the same step, so
## that the preview moves exactly like enemies.
##
## Heights and steps are worked out by FlowCore, which is C++ (native/src/flow_core.cpp), because
## there are so many of them. The numbers that they go by are here.
##
## Making a field takes a moment, so it is done in the background. Until a new one is
## ready the old one is used with the walls of now: see see_walls.
class_name FlowField
extends RefCounted

const SIZE: int = BuildGrid.GRID_SIZE
## The room a body keeps to buildings. Gaps of one cell must stay passable.
const MARGIN: float = 0.25
## The most a slope can push, as a part of the speed towards the Town Hall. Below 1,
## so that every body gets there in the end.
const MAX_SLIDE: float = 0.7
## A way is straight while it is within this of where it went over the last cells, as the cosine
## of an angle, and how many cells that are.
const STRAIGHT: float = 0.82
const STRAIGHT_LENGTH: float = 4.0
## Bodies swing to the side by at most this angle, in radians, and get back on course
## over this much height. Close to the goal they swing less.
const MAX_BEND: float = 0.6
const LANE_LENGTH: float = 10.0
const LANE_FADE: float = 12.0
## After running into a wall or cliff, a body follows the flow without swinging or
## sliding for so many seconds. Otherwise the push could hold it there forever.
const STEADY_TIME: float = 1.0
## A way is a gap where it is at most this many cells wide.
const GAP_WIDTH: int = 4
## Enemies of a wave that a gap has room for, for each cell of its width. Small and fast ones
## count for less, see EnemyData.room_taken.
const ROOM_PER_CELL: float = 12.0
## How much longer a way around may be, in seconds on plain ground, for each time over that a
## gap is full, and at most.
const CROWD_WAIT: float = 10.0
const LONGEST_WAIT: float = 40.0
## At most this share of the enemies goes around.
const MOST_DETOUR: float = 0.5
## Gaps this close to the Town Hall don't count, because everybody has to get there.
const NEAR_GOAL: float = 5.0
## How much longer the way seems for each cell that is narrower than a type likes, in cells of plain
## ground.
const SQUEEZE: float = 4.0

## How far from each other the points are that follow keeps of a line.
const POINT_SPACING: float = 0.4

const NUMBERS: Dictionary = {
	"margin": MARGIN, "max_slide": MAX_SLIDE, "straight": STRAIGHT,
	"straight_length": STRAIGHT_LENGTH, "max_bend": MAX_BEND, "lane_length": LANE_LENGTH,
	"lane_fade": LANE_FADE, "steady_time": STEADY_TIME, "gap_width": GAP_WIDTH,
	"room_per_cell": ROOM_PER_CELL, "crowd_wait": CROWD_WAIT, "longest_wait": LONGEST_WAIT,
	"most_detour": MOST_DETOUR, "near_goal": NEAR_GOAL,
	"squeeze": SQUEEZE,
}


## Where a body ends that follow has sent on its way.
class Line:
	var points: PackedVector3Array
	## The cell of the building that it attacks, or (-1, -1).
	var end: Vector2i
	## True if that closes the only way.
	var is_shut_in: bool


var _core := FlowCore.new()


## crowds says how many enemies are expected from where, as {"at": Vector3, "count": float}.
func _init(ground: FlowGround, layout: FlowLayout, crowds: Array[Dictionary] = []) -> void:
	_core.set_numbers(SIZE, NUMBERS)
	_core.set_ground(ground.cost, ground.drag, ground.slide, ground.tight, {
		"climb": ground.climb, "momentum": ground.momentum, "spread": ground.spread,
		"charges": ground.charge != null,
		"run_up": ground.charge.run_up if ground.charge != null else 0.0,
		"faster": ground.charge.faster if ground.charge != null else 1.0,
		"needs_gap": ground.needs_gap, "likes_gap": ground.likes_gap,
	})
	_core.set_layout(layout.walls, layout.corners, layout.goal, layout.targets)
	see_walls(layout)
	var places := PackedVector3Array()
	var sizes := PackedFloat64Array()
	for crowd: Dictionary in crowds:
		places.append(crowd.at)
		sizes.append(crowd.count)
	_core.make(places, sizes)


## Take note of the walls that stand now, without changing the ways.
func see_walls(now: FlowLayout) -> void:
	_core.see_walls(now.walls, now.tight)


## True if there is a way to the Town Hall that no building closes.
func is_open(at: Vector3) -> bool:
	return _core.is_open(at)


## The cell of the building that a body here has to attack, because it closes the way or is
## where it was going, or (-1, -1) if its way goes on.
func building_ahead(at: Vector3) -> Vector2i:
	return _cell_of(_core.building_ahead(at))


## Which way it goes down from a spot, or zero if nothing gets there.
func way_at(at: Vector3) -> Vector2:
	return _core.way_at(at)


## True if somebody can be drawn beside their way by an offset without cutting into a building,
## here and a little further on.
func has_room(at: Vector3, offset: Vector3, facing: Vector3, radius: float) -> bool:
	return _core.has_room(at, offset, facing, radius)


## Move the enemies of a type whose turn it is, each for as long as it has waited. Those that have
## a building ahead stay where they are, and are returned as HordeUnit -> cell of that building.
func move(swarm: Swarm, kind: int) -> Dictionary:
	var stopped := _core.move_swarm(
		swarm, kind, Terrain.shown_heights(), HordeManager.SPREAD_SPEED)
	var held: Dictionary = {}
	for i: int in range(0, stopped.size(), 2):
		held[stopped[i]] = _cell_of(stopped[i + 1])
	return held


## Move some of them closer to the building that is ahead of them.
func move_on(units: Array[HordeUnit]) -> void:
	_core.move_on(units, Terrain.shown_heights(), HordeManager.SPREAD_SPEED)


## Let a body run from a spot until it gets to a building that it attacks from so far away, for
## at most so many steps.
func follow(
		start: Vector3, lane: float, spill: float, speed: float, reach: float,
		time_step: float, most_steps: int) -> Line:
	var found := _core.follow(start, lane, spill, speed, reach, time_step, most_steps, POINT_SPACING)
	var result := Line.new()
	result.points = found[0]
	result.end = _cell_of(found[1])
	result.is_shut_in = found[2]
	return result


static func _cell_of(i: int) -> Vector2i:
	return Vector2i(i % SIZE, i / SIZE) if i >= 0 else Vector2i(-1, -1)
