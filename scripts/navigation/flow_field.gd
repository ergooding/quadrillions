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
## Movement is here too (step), so that the route preview moves exactly like enemies.
##
## Making a field takes a while, so it is done in the background. Until a new one is
## ready the old one is used with the walls of now: see walls.
class_name FlowField
extends RefCounted

const SIZE: int = BuildGrid.GRID_SIZE
## The room a body keeps to buildings. Gaps of one cell must stay passable.
const MARGIN: float = 0.25
## The most a slope can push, as a part of the speed towards the Town Hall. Below 1,
## so that every body gets there in the end.
const MAX_SLIDE: float = 0.7
## Bodies swing to the side by at most this angle, in radians, and get back on course
## over this much height. Close to the goal they swing less.
## A way is straight while it is within this of where it went over the last cells, as the cosine
## of an angle, and how many cells that are.
const STRAIGHT: float = 0.82
const STRAIGHT_LENGTH: float = 4.0
const MAX_BEND: float = 0.6
const LANE_LENGTH: float = 10.0
const LANE_FADE: float = 12.0
## After running into a wall or cliff, a body follows the flow without swinging or
## sliding for so many seconds. Otherwise the push could hold it there forever.
const STEADY_TIME: float = 1.0
## Cells are handled in order of height, in steps of this much.
const STEP: float = 0.5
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


## Heights, and the way down from each cell.
class Surface:
	var height: PackedFloat32Array
	var down: PackedVector2Array


var ground: FlowGround = null
var layout: FlowLayout = null
## The walls that stand now. The same as the layout's, unless buildings have changed.
var walls: PackedFloat32Array = PackedFloat32Array()
var _tight: PackedByteArray = PackedByteArray()

var _open: Surface = null
## Per cell: 1 if there is an open way to the Town Hall.
var _reaches: PackedByteArray = PackedByteArray()
## Leads through buildings. Made when it is first needed.
var _breach: Surface = null
## Leads around crowded gaps. Null if there are none.
var _detour: Surface = null

## Bodies whose spill is lower than this go around crowded gaps, from 0 to 1.
var detour_share: float = 0.0


## crowds says how many enemies are expected from where, as {"at": Vector3, "count": float}.
func _init(p_ground: FlowGround, p_layout: FlowLayout, crowds: Array[Dictionary] = []) -> void:
	ground = p_ground
	layout = p_layout
	see_walls(layout)
	_open = _make_surface(false)
	_reaches = layout.reaches(ground)
	_plan_detour(crowds)


## Take note of the walls that stand now, without changing the ways.
func see_walls(now: FlowLayout) -> void:
	walls = now.walls
	_tight = now.tight


## Work out the ways through buildings now, rather than when the first body needs it.
func prepare_breach() -> void:
	if _breach == null:
		_breach = _make_surface(true)


## True if there is a way to the Town Hall that no building closes.
func is_open(at: Vector3) -> bool:
	return _reaches[_index(at)] == 1


## The cell of the building that a body here has to attack, because it closes the way or is
## where it was going, or (-1, -1) if its way goes on.
func building_ahead(at: Vector3) -> Vector2i:
	var i := _index(at)
	if _tight[i] == 0 or walls[i] > 0.0:
		return Vector2i(-1, -1)
	var best := _lowest_neighbor(i, _surface_at(i))
	# A wall that is newer than this field may have a way around it.
	if best < 0 or walls[best] == 0.0 or layout.walls[best] == 0.0:
		return Vector2i(-1, -1)
	return Vector2i(best % SIZE, best / SIZE)


## Which way it goes down from a spot, or zero if nothing gets there.
func way_at(at: Vector3) -> Vector2:
	var i := _index(at)
	return _surface_at(i).down[i]


## Move a body along for a moment.
func step(body: FlowBody, delta: float) -> void:
	var i := _index(body.position)
	if walls[i] > 0.0:
		_step_out(body, delta)
		return
	var at := Vector2(body.position.x, body.position.z)
	var surface := _surface_for(body, i)
	# Far from anything to run into, most of the checks below aren't needed.
	var is_tight := _tight[i] == 1 or ground.tight[i] == 1
	var down := _down_at(at, i, surface, is_tight)
	body.steady = maxf(body.steady - delta, 0.0)
	var strays := body.steady == 0.0
	if strays:
		var height := surface.height[i]
		var bend := minf(ground.spread / LANE_LENGTH, MAX_BEND) * minf(height / LANE_FADE, 1.0)
		down = down.rotated(bend * sin(body.lane * TAU + height / LANE_LENGTH))
	var slope := _slope_at(i)
	var speed := body.speed
	if ground.charge != null:
		_run_on(body, delta)
		if body.run >= ground.charge.run_up:
			speed *= ground.charge.faster
	var pace := speed / (ground.drag[i] * (1.0 + ground.climb * maxf(slope.dot(down), 0.0)))
	var wanted := down * pace
	if strays:
		wanted -= (slope * ground.slide[i]).limit_length(pace * MAX_SLIDE)
	var velocity := Vector2(body.velocity.x, body.velocity.z)
	velocity = velocity.lerp(wanted, 1.0 - exp(-delta / maxf(ground.momentum, 0.001)))

	if not is_tight:
		body.position = Vector3(at.x + velocity.x * delta, 0.0, at.y + velocity.y * delta)
		body.velocity = Vector3(velocity.x, 0.0, velocity.y)
		return

	# Slide along buildings: try each direction on its own.
	var caught := false
	if _fits(Vector2(at.x + velocity.x * delta, at.y)):
		at.x += velocity.x * delta
	else:
		caught = not _is_wall(at + Vector2(signf(velocity.x), 0.0))
		velocity.x = 0.0
		body.steady = STEADY_TIME
	if _fits(Vector2(at.x, at.y + velocity.y * delta)):
		at.y += velocity.y * delta
	else:
		caught = caught or not _is_wall(at + Vector2(0.0, signf(velocity.y)))
		velocity.y = 0.0
		body.steady = STEADY_TIME
	if caught:
		# On the corner of a building beside an open cell, which sliding alone
		# doesn't always get around.
		_round_corner(body, i, pace * delta)
		return
	body.position = Vector3(at.x, 0.0, at.y)
	body.velocity = Vector3(velocity.x, 0.0, velocity.y)


# ---------------------------------------------------------------------------
# Movement
# ---------------------------------------------------------------------------

## Count how far a body has gone straight on. It may bend a little, but not turn a corner.
func _run_on(body: FlowBody, delta: float) -> void:
	var way := Vector2(body.velocity.x, body.velocity.z)
	var distance := way.length() * delta
	if distance <= 0.0:
		body.run = 0.0
		return
	way = way.normalized()
	if body.run == 0.0 or way.dot(body.heading) < STRAIGHT:
		body.run = 0.0
		body.heading = way
	else:
		body.heading = body.heading.lerp(way, 1.0 - exp(-distance / STRAIGHT_LENGTH)).normalized()
	body.run += distance


## The way down at a spot, blended from the cells around it.
func _down_at(at: Vector2, own: int, surface: Surface, is_tight: bool) -> Vector2:
	var own_down := surface.down[own]
	var x := own % SIZE
	var y := own / SIZE
	var offset := at - Vector2(x + 0.5, y + 0.5)
	var side_x := 1 if offset.x >= 0.0 else -1
	var side_y := 1 if offset.y >= 0.0 else -1
	var weight_x := absf(offset.x)
	var weight_y := absf(offset.y)
	if not is_tight:
		var row := surface.down[own].lerp(surface.down[own + side_x], weight_x)
		var next := own + side_y * SIZE
		var blend := row.lerp(surface.down[next].lerp(surface.down[next + side_x], weight_x), weight_y)
		return own_down if blend.dot(own_down) < 0.2 else blend.normalized()
	var free_x := _is_free(x + side_x, y)
	var free_y := _is_free(x, y + side_y)
	var result := own_down * (1.0 - weight_x) * (1.0 - weight_y)
	if free_x:
		result += surface.down[own + side_x] * weight_x * (1.0 - weight_y)
	if free_y:
		result += surface.down[own + side_y * SIZE] * (1.0 - weight_x) * weight_y
	if free_x and free_y and _is_free(x + side_x, y + side_y):
		result += surface.down[own + side_x + side_y * SIZE] * weight_x * weight_y
	# Where streams part, the cells around can cancel each other out.
	if result.dot(own_down) < 0.2:
		return own_down
	return result.normalized()


## Go to the next cell down by way of the middle line between the two, where there is
## always room.
func _round_corner(body: FlowBody, own: int, distance: float) -> void:
	var next := _lowest_neighbor(own, _surface_for(body, own))
	if next < 0 or walls[next] > 0.0:
		return
	var middle := Vector3(own % SIZE + 0.5, 0.0, own / SIZE + 0.5)
	var next_middle := Vector3(next % SIZE + 0.5, 0.0, next / SIZE + 0.5)
	var along := middle.direction_to(next_middle)
	var from := body.position
	# The closest spot on the middle line, and from there on to the next cell.
	var on_line := middle + along * (from - middle).dot(along)
	var target := next_middle if from.distance_to(on_line) < 0.01 else on_line
	body.position = from.move_toward(target, distance)
	body.velocity = from.direction_to(target) * minf(body.speed, body.velocity.length())


func _lowest_neighbor(i: int, surface: Surface) -> int:
	var height := surface.height
	var best := -1
	var best_height := height[i]
	for next: int in _neighbors(i):
		if height[next] < best_height:
			best = next
			best_height = height[next]
	return best


## A building was put on top of the body. Go to the nearest free cell.
func _step_out(body: FlowBody, delta: float) -> void:
	var cell := BuildGrid.world_to_cell(body.position)
	var best := body.position
	var best_distance := INF
	for reach: int in range(1, SIZE):
		for x: int in range(cell.x - reach, cell.x + reach + 1):
			for y: int in range(cell.y - reach, cell.y + reach + 1):
				if not _is_free(x, y):
					continue
				var middle := Vector3(x + 0.5, 0.0, y + 0.5)
				var distance := body.position.distance_squared_to(middle)
				if distance < best_distance:
					best = middle
					best_distance = distance
		if best_distance < INF:
			break
	body.velocity = body.position.direction_to(best) * body.speed
	body.position = body.position.move_toward(best, body.speed * delta)


func _fits(at: Vector2) -> bool:
	for side_x: float in [-MARGIN, MARGIN]:
		for side_y: float in [-MARGIN, MARGIN]:
			if _is_wall(at + Vector2(side_x, side_y)):
				return false
	return true


## How much the ground rises in a cell, and which way.
func _slope_at(i: int) -> Vector2:
	var corner := i + i / SIZE
	var a := layout.corners[corner]
	var b := layout.corners[corner + 1]
	var c := layout.corners[corner + SIZE + 1]
	var d := layout.corners[corner + SIZE + 2]
	return Vector2(b - a + d - c, c - a + d - b) * 0.5


## True for buildings, cliffs, lakes and everything off the map.
func _is_wall(at: Vector2) -> bool:
	return not _is_free(floori(at.x), floori(at.y))


func _is_free(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= SIZE or y >= SIZE:
		return false
	var i := y * SIZE + x
	return walls[i] == 0.0 and ground.cost[i] > 0.0


func _index(at: Vector3) -> int:
	return clampi(floori(at.z), 0, SIZE - 1) * SIZE + clampi(floori(at.x), 0, SIZE - 1)


# ---------------------------------------------------------------------------
# Heights
# ---------------------------------------------------------------------------

## The heights that a body in a cell follows.
func _surface_for(body: FlowBody, i: int) -> Surface:
	if _detour != null and body.spill < detour_share and _reaches[i] == 1:
		return _detour
	return _surface_at(i)


func _surface_at(i: int) -> Surface:
	if _reaches[i] == 1:
		return _open
	if _breach == null:
		_breach = _make_surface(true)
	return _breach


func _neighbors(i: int) -> PackedInt32Array:
	var result := PackedInt32Array()
	var x := i % SIZE
	if x > 0:
		result.append(i - 1)
	if x < SIZE - 1:
		result.append(i + 1)
	if i >= SIZE:
		result.append(i - SIZE)
	if i < SIZE * (SIZE - 1):
		result.append(i + SIZE)
	return result


## extra_cost has cells that take longer than the ground says, by how much.
func _make_surface(through_buildings: bool, extra_cost: Dictionary = {}) -> Surface:
	# A border of cells that are never reached saves checking for the map's edge.
	var width := SIZE + 2
	var height := PackedFloat32Array()
	height.resize(width * width)
	height.fill(INF)
	var cost := PackedFloat32Array()
	cost.resize(width * width)   # 0 = closed
	# How long the climb to each cell's middle takes.
	var climb := PackedFloat32Array()
	climb.resize(width * width)
	var corners := layout.corners
	var per_corner := ground.climb * 0.25
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var i := y * SIZE + x
			var corner := i + y
			climb[(y + 1) * width + x + 1] = per_corner * (
				corners[corner] + corners[corner + 1]
				+ corners[corner + SIZE + 1] + corners[corner + SIZE + 2]
			)
			var wall := layout.walls[i]
			if wall == 0.0:
				cost[(y + 1) * width + x + 1] = ground.cost[i]
			elif through_buildings:
				cost[(y + 1) * width + x + 1] = wall

	for i: int in extra_cost:
		cost[(i / SIZE + 1) * width + i % SIZE + 1] += extra_cost[i]

	# Spread from the goal, lowest cells first. A cell is looked at again if a
	# lower height for it turns up later.
	var sides := PackedInt32Array([-1, 1, -width, width])
	var steps: Array[PackedInt32Array] = [PackedInt32Array()]
	for i: int in layout.goal:
		var padded := (i / SIZE + 1) * width + i % SIZE + 1
		height[padded] = 0.0
		cost[padded] = 0.0
		steps[0].append(padded)
	for i: int in layout.targets:
		var padded := (i / SIZE + 1) * width + i % SIZE + 1
		height[padded] = layout.targets[i]
		cost[padded] = 0.0
		var slot := int(height[padded] / STEP)
		while steps.size() <= slot:
			steps.append(PackedInt32Array())
		steps[slot].append(padded)
	var current := 0
	while current < steps.size():
		var next := 0
		while next < steps[current].size():
			var i := steps[current][next]
			next += 1
			if int(height[i] / STEP) != current:
				continue   # it got a lower height and was handled before
			for side: int in sides:
				var j := i + side
				var here := cost[j]
				if here == 0.0:
					continue
				# Going on to a neighbor that lies higher takes longer.
				var level := climb[j]
				var a := minf(
					height[j - 1] + maxf(climb[j - 1] - level, 0.0),
					height[j + 1] + maxf(climb[j + 1] - level, 0.0)
				)
				var b := minf(
					height[j - width] + maxf(climb[j - width] - level, 0.0),
					height[j + width] + maxf(climb[j + width] - level, 0.0)
				)
				var reached := minf(a, b) + here
				if absf(a - b) < here:
					reached = (a + b + sqrt(2.0 * here * here - (a - b) * (a - b))) * 0.5
				if reached < height[j] - 0.0001:
					height[j] = reached
					var slot := int(reached / STEP)
					while steps.size() <= slot:
						steps.append(PackedInt32Array())
					steps[slot].append(j)
		current += 1

	var result := Surface.new()
	result.height.resize(SIZE * SIZE)
	result.down.resize(SIZE * SIZE)
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var j := (y + 1) * width + x + 1
			var h := height[j]
			result.height[y * SIZE + x] = h
			if h == INF:
				continue
			var level := climb[j]
			var left := height[j - 1] + maxf(climb[j - 1] - level, 0.0)
			var right := height[j + 1] + maxf(climb[j + 1] - level, 0.0)
			var up := height[j - width] + maxf(climb[j - width] - level, 0.0)
			var below := height[j + width] + maxf(climb[j + width] - level, 0.0)
			result.down[y * SIZE + x] = Vector2(
				maxf(0.0, h - right) if right < left else -maxf(0.0, h - left),
				maxf(0.0, h - below) if below < up else -maxf(0.0, h - up)
			).normalized()
	return result


# ---------------------------------------------------------------------------
# Crowds
# ---------------------------------------------------------------------------

## Follow the way of every crowd, and find the gaps that are too narrow for it. A second set
## of heights counts the wait there as part of the way, and as many as don't fit follow that.
## If there is no quicker way around, both lead through the same gap.
func _plan_detour(crowds: Array[Dictionary]) -> void:
	var loads: Dictionary = {}    # cell on a way through a gap -> how many come through
	var gaps: Dictionary = {}     # the same cell -> all cells across the gap there
	for crowd: Dictionary in crowds:
		var i := _index(crowd.at)
		while i >= 0 and _reaches[i] == 1 and _open.height[i] > NEAR_GOAL:
			if not gaps.has(i):
				gaps[i] = _across(i)
			if not gaps[i].is_empty():
				loads[i] = loads.get(i, 0.0) + crowd.count
			i = _lowest_neighbor(i, _open)
	var extra: Dictionary = {}
	var depths: Dictionary = {}   # the same cell -> how many cells deep its gap is
	for i: int in loads:
		var full: float = loads[i] / (gaps[i].size() * ROOM_PER_CELL)
		if full <= 1.0:
			continue
		detour_share = maxf(detour_share, minf(1.0 - 1.0 / full, MOST_DETOUR))
		# A gap can be several cells deep, and is only waited for once.
		if not depths.has(i):
			var stretch := PackedInt32Array([i])
			depths[i] = 0
			var at := 0
			while at < stretch.size():
				for next: int in _neighbors(stretch[at]):
					if loads.has(next) and not depths.has(next):
						depths[next] = 0
						stretch.append(next)
				at += 1
			for cell: int in stretch:
				depths[cell] = stretch.size()
		var wait: float = minf((full - 1.0) * CROWD_WAIT, LONGEST_WAIT) / depths[i]
		for cell: int in gaps[i]:
			extra[cell] = maxf(extra.get(cell, 0.0), wait)
	if not extra.is_empty():
		_detour = _make_surface(false, extra)


## The free cells from one side of a gap to the other, or none if the way is wide here.
func _across(i: int) -> PackedInt32Array:
	var best := PackedInt32Array()
	for along: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var cells := PackedInt32Array([i])
		for way: Vector2i in [along, -along]:
			var at := Vector2i(i % SIZE, i / SIZE) + way
			while _is_free(at.x, at.y) and cells.size() <= GAP_WIDTH:
				cells.append(at.y * SIZE + at.x)
				at += way
		if cells.size() <= GAP_WIDTH and (best.is_empty() or cells.size() < best.size()):
			best = cells
	return best


## True if nothing stands or lies in the way at a spot. For drawing bodies beside their way.
func has_room(at: Vector3) -> bool:
	return _is_free(floori(at.x), floori(at.z))
