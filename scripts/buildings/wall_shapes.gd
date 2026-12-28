## WallShapes — which cells a line, a circle or a part of a circle goes through. In all of
## them each cell touches the next at a side or a corner, so what is built has no gaps.
## BuildingPlacer uses it for buildings that are drawn.
class_name WallShapes
extends RefCounted


## Lines go in steps of this many degrees.
const ANGLE_STEP: int = 5


## The direction from one cell to another in whole steps, in degrees. 0 is along x, and it
## grows toward y, as angles of vectors do.
static func snapped_angle(from: Vector2i, to: Vector2i) -> int:
	return roundi(rad_to_deg(Vector2(to - from).angle()) / ANGLE_STEP) * ANGLE_STEP


## A straight line in the direction of snapped_angle, up to the point that is closest to
## where it should end. Each cell is one further along the longer side and at most one aside.
static func line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var direction := Vector2.from_angle(deg_to_rad(snapped_angle(from, to)))
	var longer := maxf(absf(direction.x), absf(direction.y))
	var length := roundi(Vector2(to - from).dot(direction) * longer)
	var result: Array[Vector2i] = []
	for i: int in range(length + 1):
		result.append(from + Vector2i((direction / longer * i).round()))
	return result


## Along the longer side first, and then around a corner to the end.
static func corner(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var size := (to - from).abs()
	var turn := Vector2i(to.x, from.y) if size.x >= size.y else Vector2i(from.x, to.y)
	var result := line(from, turn)
	result.append_array(line(turn, to).slice(1))
	return result


## A whole circle, in the order of the angle. The center is in cells, and halfway between
## cells for something that is an even number of them wide. A cell of which the middle is
## exactly on the circle is always part of it.
static func circle(center: Vector2, radius: float) -> Array[Vector2i]:
	var found: Dictionary = {}
	for axis: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		# On the two sides that face along this axis, each row across has one cell.
		var across := 1 - axis
		for row: int in range(ceili(center[across] - radius), floori(center[across] + radius) + 1):
			var aside := row - center[across]
			var part := fposmod(center[axis], 1.0)
			var out := roundf(sqrt(maxf(radius * radius - aside * aside, 0.0)) - part) + part
			if out < absf(aside):
				continue   # belongs to the other axis
			for side: int in [-1, 1]:
				var cell := Vector2i.ZERO
				cell[axis] = roundi(center[axis] + out * side)
				cell[across] = row
				found[cell] = true
	var cells: Array[Vector2i] = []
	cells.assign(found.keys())
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (Vector2(a) - center).angle() < (Vector2(b) - center).angle())
	# Leave out a corner whose neighbors touch without it.
	var i := 0
	while i < cells.size() and cells.size() > 4:
		var gap := (cells[i - 1] - cells[(i + 1) % cells.size()]).abs()
		var is_exact := is_equal_approx((Vector2(cells[i]) - center).length(), radius)
		if maxi(gap.x, gap.y) <= 1 and not is_exact:
			cells.remove_at(i)
		else:
			i += 1
	return cells


## The part of a circle that starts at an angle and goes on for another, which is negative
## for the other way around. From a full turn on it is the whole circle.
static func part_of_circle(
		center: Vector2, radius: float, start: float, turn: float) -> Array[Vector2i]:
	var cells := circle(center, radius)
	var first := 0
	for i: int in range(cells.size()):
		if (
			absf(angle_difference(start, (Vector2(cells[i]) - center).angle()))
			< absf(angle_difference(start, (Vector2(cells[first]) - center).angle()))
		):
			first = i
	var direction := -1 if turn < 0.0 else 1
	var first_angle := (Vector2(cells[first]) - center).angle()
	# A cell counts from halfway to it.
	var reach := absf(turn) + 0.5 / radius
	var result: Array[Vector2i] = [cells[first]]
	for i: int in range(1, cells.size()):
		var cell := cells[posmod(first + i * direction, cells.size())]
		if fposmod(((Vector2(cell) - center).angle() - first_angle) * direction, TAU) > reach:
			break
		result.append(cell)
	return result
