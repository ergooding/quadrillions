## WayGrid — finds ways for one kind of Travel that the navmesh doesn't know: for those who are
## wider than a cell, climb, or break through. NavManager makes one for each kind when it is first
## asked, and keeps it up to date.
##
## It is A* on the grid. A point stands for the whole square that somebody covers, by its
## first cell, so everybody keeps to walls and gaps as they do on the navmesh.
class_name WayGrid
extends RefCounted

## How far apart the spots are that are looked at to cut a corner, in cells.
const LOOK_STEP: float = 0.25

var _travel: Travel = null
var _grid: AStarGrid2D = AStarGrid2D.new()
var _pace: PackedFloat32Array = PackedFloat32Array()   # of every cell, without buildings
var _built: Dictionary = {}   # cells that a building closes


func _init(travel: Travel) -> void:
	_travel = travel
	var size := BuildGrid.GRID_SIZE
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i.ONE * (size + 1 - travel.width))
	# Whatever touches at a corner is closed.
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_pace.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			_pace[y * size + x] = travel.pace_on(Vector2i(x, y))
	for cell: Vector2i in BuildGrid.closed_cells():
		_built[cell] = true
	for y: int in range(_grid.region.size.y):
		for x: int in range(_grid.region.size.x):
			_set_point(x, y)


## The ground of some cells has changed.
func open(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		_pace[cell.y * BuildGrid.GRID_SIZE + cell.x] = _travel.pace_on(cell)
		_set_points_with(cell)


## Buildings came or went.
func follow_buildings() -> void:
	var before := _built
	_built = {}
	for cell: Vector2i in BuildGrid.closed_cells():
		_built[cell] = true
	for cell: Vector2i in _built:
		if not before.has(cell):
			_set_points_with(cell)
	for cell: Vector2i in before:
		if not _built.has(cell):
			_set_points_with(cell)


## The way from one spot to another, or as close as one gets, around circles with their size in y.
func find_path(
	from: Vector3, to: Vector3, around: PackedVector3Array = PackedVector3Array()
) -> PackedVector3Array:
	var closed := _close(around)
	var path := _find(from, to)
	for point: Vector2i in closed:
		_grid.set_point_solid(point, false)
	return path


## Close the points in circles that are open. Returns them.
func _close(circles: PackedVector3Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for circle: Vector3 in circles:
		var middle := _to_point(circle)
		var reach := ceili(circle.y)
		var box := Rect2i(Vector2i(middle.round()), Vector2i.ONE).grow(reach).intersection(_grid.region)
		for x: int in range(box.position.x, box.end.x):
			for y: int in range(box.position.y, box.end.y):
				var point := Vector2i(x, y)
				if Vector2(point).distance_to(middle) < circle.y and not _grid.is_point_solid(point):
					_grid.set_point_solid(point, true)
					result.append(point)
	return result


func _find(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start := _nearest_open(from)
	var ids := _grid.get_id_path(start, _nearest_open(to), true)
	var path := PackedVector3Array()
	if ids.is_empty():
		return path
	# From where it is, unless it has to step out of something first.
	var at := _to_point(from)
	if _pace_of(at) == 0.0:
		at = Vector2(start)
		path.append(_to_world(at))
	var i := 0
	while i < ids.size():
		# As far as it goes straight on over the same kind of ground.
		var next := i
		while next + 1 < ids.size() and _is_straight(at, Vector2(ids[next + 1])):
			next += 1
		at = Vector2(ids[next])
		path.append(_to_world(at))
		i = next + 1
	return path


## True if something with its middle on a straight line fits everywhere along it.
func is_open_line(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to) / LOOK_STEP)
	for i: int in range(steps + 1):
		if _pace_of(_to_point(from.lerp(to, float(i) / maxi(steps, 1)))) == 0.0:
			return false
	return true


## A spot, or the nearest one with enough room.
func standable(at: Vector3) -> Vector3:
	return at if _pace_of(_to_point(at)) > 0.0 else _to_world(Vector2(_nearest_open(at)))


func _set_points_with(cell: Vector2i) -> void:
	for y: int in range(maxi(cell.y - _travel.width + 1, 0), mini(cell.y + 1, _grid.region.size.y)):
		for x: int in range(maxi(cell.x - _travel.width + 1, 0), mini(cell.x + 1, _grid.region.size.x)):
			_set_point(x, y)


func _set_point(x: int, y: int) -> void:
	var slowest := INF
	for cell_y: int in range(y, y + _travel.width):
		for cell_x: int in range(x, x + _travel.width):
			var pace := _pace[cell_y * BuildGrid.GRID_SIZE + cell_x]
			if pace > 0.0 and _built.has(Vector2i(cell_x, cell_y)):
				pace = 0.0
			slowest = minf(slowest, pace)
	var point := Vector2i(x, y)
	_grid.set_point_solid(point, slowest == 0.0)
	_grid.set_point_weight_scale(point, 1.0 / slowest if slowest > 0.0 else 1.0)


## The place on the grid of a square with its middle at a spot, also between points.
func _to_point(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z) - Vector2.ONE * _travel.width * 0.5


func _to_world(point: Vector2) -> Vector3:
	var middle := point + Vector2.ONE * _travel.width * 0.5
	return Vector3(middle.x, 0.0, middle.y)


## The slowest pace under a square that may lie between points, or 0 if it doesn't fit there.
func _pace_of(point: Vector2) -> float:
	var result := INF
	var from := Vector2i((point + Vector2.ONE * 0.01).floor())
	var to := Vector2i((point - Vector2.ONE * 0.01).ceil())
	for x: int in range(from.x, maxi(to.x, from.x) + 1):
		for y: int in range(from.y, maxi(to.y, from.y) + 1):
			var id := Vector2i(x, y)
			if not _grid.is_in_boundsv(id) or _grid.is_point_solid(id):
				return 0.0
			result = minf(result, 1.0 / _grid.get_point_weight_scale(id))
	return result


## True if nothing is in the way of a straight line, and the ground is the same all along it.
func _is_straight(from: Vector2, to: Vector2) -> bool:
	var pace := _pace_of(to)
	var steps := ceili(from.distance_to(to) / LOOK_STEP)
	for i: int in range(steps):
		if not is_equal_approx(_pace_of(from.lerp(to, float(i) / steps)), pace):
			return false
	return pace > 0.0


func _nearest_open(at: Vector3) -> Vector2i:
	var region := _grid.region
	var wanted := Vector2i(_to_point(at).round()).clamp(Vector2i.ZERO, region.size - Vector2i.ONE)
	if not _grid.is_point_solid(wanted):
		return wanted
	for reach: int in range(1, region.size.x):
		var best := wanted
		var best_distance := INF
		var ring := Rect2i(wanted, Vector2i.ONE).grow(reach).intersection(region)
		for x: int in range(ring.position.x, ring.end.x):
			for y: int in range(ring.position.y, ring.end.y):
				var point := Vector2i(x, y)
				var distance := (point - wanted).length_squared()
				if distance < best_distance and not _grid.is_point_solid(point):
					best = point
					best_distance = distance
		if best_distance < INF:
			return best
	return wanted
