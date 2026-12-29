## OpenAreas — which open cells hang together, so that NavManager knows at once where one can't
## walk. Finding that out on the navmesh means searching all of it in vain, which takes 30 to 60
## times as long as finding a way.
##
## Like the navmesh, it joins cells that share a side, not those that touch at a corner. It is
## made from runs of open cells, row by row, which takes a few milliseconds for the whole map.
class_name OpenAreas
extends RefCounted

## A closed cell, or one off the map.
const NONE: int = -1
## The edge of a cell that the navmesh leaves out, in world units, and a little more.
const EDGE: float = 0.3

var _size: int = 0
var _starts: PackedInt32Array = PackedInt32Array()   # of the runs, as cell numbers
var _ends: PackedInt32Array = PackedInt32Array()     # behind their last cells
var _areas: PackedInt32Array = PackedInt32Array()    # which area each is part of
var _rows: PackedInt32Array = PackedInt32Array()     # the first run of each row, and the end


## Closed has 1 for every cell that nobody can walk on, row by row.
func _init(closed: PackedByteArray, size: int) -> void:
	_size = size
	for y: int in range(size):
		_rows.append(_starts.size())
		var row_end := (y + 1) * size
		var above := _rows[y - 1] if y > 0 else 0
		var above_end := _rows[y]
		var start := closed.find(0, y * size)
		while start != -1 and start < row_end:
			var end := closed.find(1, start)
			if end == -1 or end > row_end:
				end = row_end
			var run := _starts.size()
			_starts.append(start)
			_ends.append(end)
			_areas.append(run)
			# Join it with the runs above that share a side with it.
			while above < above_end and _ends[above] <= start - size:
				above += 1
			while above < above_end and _starts[above] < end - size:
				_join(above, run)
				if _ends[above] >= end - size:
					break   # it may touch the next run too
				above += 1
			start = closed.find(0, end) if end < row_end else -1
	_rows.append(_starts.size())
	for run: int in range(_areas.size()):
		_areas[run] = _first_of(run)


## The area a cell is part of, or NONE.
func area_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= _size or cell.y >= _size:
		return NONE
	var number := cell.y * _size + cell.x
	for run: int in range(_rows[cell.y], _rows[cell.y + 1]):
		if number < _ends[run]:
			return _areas[run] if number >= _starts[run] else NONE
	return NONE


## The spot in an area that is nearest to another spot.
func nearest_in(area: int, to: Vector3) -> Vector3:
	var best := to
	var best_distance := INF
	var middle := clampi(floori(to.z), 0, _size - 1)
	for away: int in range(_size):
		if away >= 1 and (away - 1.0) * (away - 1.0) > best_distance:
			break
		for y: int in ([middle] if away == 0 else [middle - away, middle + away]):
			if y < 0 or y >= _size:
				continue
			for run: int in range(_rows[y], _rows[y + 1]):
				if _areas[run] != area:
					continue
				var at := Vector3(
					clampf(to.x, _starts[run] - y * _size + EDGE, _ends[run] - y * _size - EDGE),
					0.0, clampf(to.z, y + EDGE, y + 1 - EDGE))
				var distance := Vector2(at.x - to.x, at.z - to.z).length_squared()
				if distance < best_distance:
					best = at
					best_distance = distance
	return best


func _join(a: int, b: int) -> void:
	var first := _first_of(a)
	var second := _first_of(b)
	_areas[maxi(first, second)] = mini(first, second)


func _first_of(run: int) -> int:
	while _areas[run] != run:
		_areas[run] = _areas[_areas[run]]
		run = _areas[run]
	return run
