## Terrain — autoload singleton.
## The ground of the current run: the map, and how buildings have flattened it.
##
## Everything in the game is worked out on flat ground: positions have y = 0, and
## height only matters to how enemies flow (see FlowField). It is added when
## something is drawn, with lift() or a material from drape().
##
## A building stands on a level plane, at the median height its footprint had by
## nature. Around it the ground slopes back to its natural height. The shape always
## follows from the natural heights and the buildings that stand, so the order they
## were built in doesn't matter, and removing one brings the ground back.
extends Node

## Emitted when buildings have changed the shape of an area, in cells.
signal reshaped(area: Rect2i)

## Emitted when what stood on some cells is gone, or never was there. The map is already up to
## date.
signal cleared(cells: Array[Vector2i])

## Emitted after that with those that nobody could pass before, if any. BuildGrid reports a
## changed layout right after this.
signal opened(cells: Array[Vector2i])

## Emitted when something was gathered from a cell and there is some left.
signal gathered_from(cell: Vector2i)

## Emitted when the ground is drawn in another shape, also for buildings that are only planned.
signal drawn

const SIZE: int = BuildGrid.GRID_SIZE
## Corners along each side.
const CORNERS: int = SIZE + 1
## How far below its shore a lake is drawn.
const WATER_DROP: float = 0.30
## How many cells around a building the ground takes to get back to its own height.
const RING: int = 3

## The map being played. Set with begin().
var map: MapData = null

## The next run's seed, or 0 to pick a new one. Set it before the scene is reloaded.
var next_seed: int = 0

## Heights of the corners now, and as they are drawn: the latter also has the
## buildings that are only planned.
var _heights: PackedFloat32Array = PackedFloat32Array()
var _shown: PackedFloat32Array = PackedFloat32Array()
var _highest: float = 0.0
## Footprint -> height of its plane, for the buildings that shape the ground.
var _planes: Dictionary = {}
var _planned: Dictionary = {}
## The same as _planes for the ground as it is shown, so with the planned ones.
var _shown_planes: Dictionary = {}
## Footprint -> the cells whose ground it can shape. See _spread_of.
var _spreads: Dictionary = {}
var _outdated: bool = false
## What made the map, until the natives have settled for good.
var _generator: MapGenerator = null
var _texture: ImageTexture = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	BuildGrid.buildings_changed.connect(_on_buildings_changed)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _on_buildings_changed())
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _on_buildings_changed())
	_texture = ImageTexture.create_from_image(
		Image.create(CORNERS, CORNERS, false, Image.FORMAT_RF)
	)


## Start a run on a new map. Without a civilization, the seed picks one, and without a number of
## settlements the map decides.
func begin(recipe: MapRecipe, civilization: Civilization = null, settlements: int = 0) -> void:
	while next_seed == 0:
		next_seed = randi_range(1, 999999)
	if civilization == null:
		civilization = Civilization.of_seed(next_seed)
	var generator := MapGenerator.begin(recipe, civilization, next_seed, settlements)
	next_seed = 0
	begin_on(generator.map())
	_generator = generator


## Start a run on a map that is there already, such as one from a saved game.
func begin_on(new_map: MapData) -> void:
	map = new_map
	_generator = null
	BuildGrid.closed_ground = map.closed_cells()
	_planes = {}
	_planned = {}
	_shown_planes = {}
	_spreads = {}
	_heights = map.heights.duplicate()
	_shown = _heights.duplicate()
	_highest = 0.0
	for height: float in _heights:
		_highest = maxf(_highest, height)
	_outdated = true
	_draw()


## The run starts around a cell, and the natives settle away from it. Call it right after begin,
## before anything else reads what is on the map.
func settle_around(cell: Vector2i) -> void:
	_generator.settle_around(Vector2(cell) + Vector2.ONE * 0.5)
	begin_on(map)


## The Town Hall is going to stand with its middle on a cell. Call it before anything is built
## and before anything asks where the natives come from.
func land_at(cell: Vector2i) -> void:
	MapGenerator.move_home(map, cell)


func _process(_delta: float) -> void:
	refresh()


# ---------------------------------------------------------------------------
# Questions about the ground
# ---------------------------------------------------------------------------

## True if nobody can cross a cell because of the ground or what is scattered on it, or it
## is off the map.
func is_closed(cell: Vector2i) -> bool:
	return not BuildGrid.is_open_ground(cell)


## True if woodcutters can clear a cell.
func is_fellable(cell: Vector2i) -> bool:
	return fellable_at(cell) != null


## How woodcutters can clear a cell, or null.
func fellable_at(cell: Vector2i) -> FellableAbility:
	var thing := map.scenery_at(cell) if BuildGrid.contains(cell) else null
	return FellableAbility.of(thing) if thing != null else null


## Why the ground of a footprint can't be built on, or "".
func problem(footprint: Rect2i) -> String:
	var out_of_reach := false
	for x: int in range(footprint.position.x, footprint.end.x):
		for y: int in range(footprint.position.y, footprint.end.y):
			var cell := Vector2i(x, y)
			if not BuildGrid.contains(cell):
				return "That is off the map."
			if is_closed(cell):
				return "Can't build on a %s.%s" % [
					_closed_by(cell).to_lower(),
					" Woodcutters can clear it." if is_fellable(cell) else ""
				]
			var thing := map.scenery_at(cell)
			if thing != null and FindAbility.of(thing) != null:
				return "Send a unit to take what is in the %s first." % thing.display_name.to_lower()
			if map.is_known_settled(cell):
				return "Locals live there."
			out_of_reach = out_of_reach or map.reachable[y * SIZE + x] == 0
	return "There is no way there." if out_of_reach else ""


## The name of what keeps everybody off a cell.
func _closed_by(cell: Vector2i) -> String:
	if map.is_blocked(cell):
		return map.scenery_at(cell).display_name
	return map.type_at(cell).display_name


## The height of the plane a building stands on: the median of its cells by nature.
func plane_height(footprint: Rect2i) -> float:
	var cells := PackedFloat32Array()
	for x: int in range(footprint.position.x, footprint.end.x):
		for y: int in range(footprint.position.y, footprint.end.y):
			var i := y * CORNERS + x
			cells.append((
				map.heights[i] + map.heights[i + 1]
				+ map.heights[i + CORNERS] + map.heights[i + CORNERS + 1]
			) * 0.25)
	cells.sort()
	var middle := cells.size() / 2
	if cells.size() % 2 == 1:
		return cells[middle]
	return (cells[middle - 1] + cells[middle]) * 0.5


## The height of the ground at a spot as it is now, without planned buildings.
func ground_height(at: Vector3) -> float:
	return _height_in(_heights, at)


## The height a building stands at, or walks at.
func floor_height(building: Node3D) -> float:
	if BuildGrid.is_walking(building):
		return ground_height(building.position)
	return plane_height(BuildGrid.footprint_of(building))


## True if a cliff lies on the straight line between two spots.
func is_cliff_between(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to) / 0.5)
	for i: int in range(1, steps):
		var cell := BuildGrid.world_to_cell(from.lerp(to, float(i) / steps))
		if BuildGrid.contains(cell) and map.type_at(cell).stops_shots:
			return true
	return false


## The same for every cell, 1 where it stops shots, for Swarm, which works out many at once.
func cells_that_stop_shots() -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(SIZE * SIZE)
	for i: int in range(result.size()):
		result[i] = 1 if map.type_at(Vector2i(i % SIZE, i / SIZE)).stops_shots else 0
	return result


## The height of the highest ground.
func highest() -> float:
	return _highest


## The heights of all corners as they are now.
func heights() -> PackedFloat32Array:
	refresh()
	return _heights


## The heights of all corners if some buildings stood as well, and others didn't.
func heights_with(added: Array[Rect2i], removed: Array[Rect2i]) -> PackedFloat32Array:
	refresh()
	var planes := _planes.duplicate()
	for footprint: Rect2i in removed:
		planes.erase(footprint)
	for footprint: Rect2i in added:
		planes[footprint] = plane_height(footprint)
	return _heights_for(planes)


# ---------------------------------------------------------------------------
# Clearing
# ---------------------------------------------------------------------------

## Have everybody draw some cells again, because the player sees now what they are like.
func show_again(cells: Array) -> void:
	var changed: Array[Vector2i] = []
	changed.assign(cells)
	cleared.emit(changed)


## Gather from a cell, up to a most. Returns how much there was. An empty cell is cleared.
func gather(cell: Vector2i, most: int) -> int:
	var taken := map.take(cell, most)
	if taken > 0 and map.amount_at(cell) == 0:
		clear([cell])
	elif taken > 0:
		gathered_from.emit(cell)
	return taken


## Take away what stands on some cells. Where it was in the way, everybody can pass from now
## on. Clear many at once in one call, because the ways are worked out again after each.
func clear(cells: Array[Vector2i]) -> void:
	var now_open: Array[Vector2i] = []
	for cell: Vector2i in cells:
		var was_closed := map.is_closed(cell)
		map.take(cell, map.amount_at(cell))   # what was left is gone too
		if map.scenery_at(cell) != null:
			map.cleared[cell] = map.scenery[cell.y * SIZE + cell.x]
		map.scenery[cell.y * SIZE + cell.x] = 0
		if was_closed and not map.is_closed(cell):
			now_open.append(cell)
			_extend_reach(cell)
	cleared.emit(cells)
	if not now_open.is_empty():
		opened.emit(now_open)
		BuildGrid.open_ground(now_open)


## Mark a cell that has opened as reachable if one beside it is, and everything that
## was closed off behind it.
func _extend_reach(cell: Vector2i) -> void:
	var sides: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	if not sides.any(func(side: Vector2i) -> bool:
		var beside := cell + side
		return BuildGrid.contains(beside) and map.reachable[beside.y * SIZE + beside.x] == 1
	):
		return
	map.reachable[cell.y * SIZE + cell.x] = 1
	var next: Array[Vector2i] = [cell]
	while not next.is_empty():
		var from: Vector2i = next.pop_back()
		for side: Vector2i in sides:
			var at := from + side
			var i := at.y * SIZE + at.x
			if BuildGrid.contains(at) and map.reachable[i] == 0 and not map.is_closed(at):
				map.reachable[i] = 1
				next.append(at)


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

## The height the ground is drawn at.
func height_at(at: Vector3) -> float:
	return _height_in(_shown, at)


## The heights of all corners as they are drawn, for FlowCore, which works out many at once.
func shown_heights() -> PackedFloat32Array:
	return _shown


## How much higher than the ground the water is drawn, which is less than 0, where it is so deep. The
## same as bank in ground.gdshader.
static func water_level(depth: float) -> float:
	return -WATER_DROP * smoothstep(0.35, 0.95, depth)


## A spot on flat ground, moved to where it is drawn.
func lift(at: Vector3) -> Vector3:
	return Vector3(at.x, at.y + height_at(at), at.z)


## Where a ray from the camera meets the ground, on flat ground, or null. It ignores
## planned buildings, or else the ground would move under the cursor.
func pick(from: Vector3, direction: Vector3) -> Variant:
	if direction.y >= -0.001:
		return null
	# Nothing is above the highest point, and everything outside the map is as high
	# as its edge.
	var distance := maxf(0.0, (from.y - _highest) / -direction.y)
	var last := from.y / -direction.y
	var step := 0.4 / maxf(Vector2(direction.x, direction.z).length(), 0.2)
	var before := distance
	while distance < last:
		var at := from + direction * distance
		if at.y <= _height_in(_heights, at):
			break
		before = distance
		distance += step
	distance = minf(distance, last)
	for i: int in range(8):
		var middle := (before + distance) * 0.5
		var at := from + direction * middle
		if at.y <= _height_in(_heights, at):
			distance = middle
		else:
			before = middle
	var hit := from + direction * distance
	return Vector3(hit.x, 0.0, hit.z)


## A material for markers that lie on the ground. It moves every point of the mesh by
## the height of the ground there, so the node itself stays at y = 0.
func drape(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter("ground_heights", _texture)
	return material


## A draped material in one color. Over the fog it also shows on unexplored land.
func marker_material(color: Color, over_fog: bool = false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	if over_fog:
		material.shader = preload("res://scripts/map/draped_over_fog.gdshader")
		material.render_priority = FogLook.PRIORITY + 1
	else:
		material.shader = preload("res://scripts/map/draped.gdshader")
	material.set_shader_parameter("color", color)
	return drape(material)


## Show the ground as if buildings with these footprints stood too.
func show_planned(footprints: Array[Rect2i]) -> void:
	var planned: Dictionary = {}
	for footprint: Rect2i in footprints:
		planned[footprint] = true
	if planned != _planned:
		_planned = planned
		_draw()


# ---------------------------------------------------------------------------
# Shaping
# ---------------------------------------------------------------------------

func _on_buildings_changed() -> void:
	_outdated = true


## Take in all buildings that came or went.
func refresh() -> void:
	if not _outdated or map == null:
		return
	_outdated = false
	var planes: Dictionary = {}
	for footprint: Rect2i in BuildGrid.footprints():
		planes[footprint] = _planes[footprint] if _planes.has(footprint) else plane_height(footprint)
	var changed := _difference(_planes, planes)
	_planes = planes
	if changed.is_empty():
		return
	_shape(_heights, changed, _planes)
	_draw()
	for footprint: Rect2i in changed:
		reshaped.emit(_area_around(footprint))


func _draw() -> void:
	var planes := _planes.duplicate()
	for footprint: Rect2i in _planned:
		planes[footprint] = plane_height(footprint)
	_shown = _heights_for(planes)
	_shown_planes = planes
	_texture.update(Image.create_from_data(
		CORNERS, CORNERS, false, Image.FORMAT_RF, _shown.to_byte_array()
	))
	drawn.emit()


## The footprints that are in only one of two sets.
static func _difference(before: Dictionary, after: Dictionary) -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for footprint: Rect2i in before:
		if not after.has(footprint):
			result.append(footprint)
	for footprint: Rect2i in after:
		if not before.has(footprint):
			result.append(footprint)
	return result


static func _area_around(footprint: Rect2i) -> Rect2i:
	return footprint.grow(RING).intersection(Rect2i(0, 0, SIZE, SIZE))


## The heights of all corners if exactly these buildings stood. It starts from the ground as it is or
## as it is shown, whichever is closer: while a wall is drawn, only its end differs from the latter.
func _heights_for(planes: Dictionary) -> PackedFloat32Array:
	var changed := _difference(_planes, planes)
	var changed_from_shown := _difference(_shown_planes, planes)
	var is_shown_closer := changed_from_shown.size() < changed.size()
	var result := (_shown if is_shown_closer else _heights).duplicate()
	_shape(result, changed_from_shown if is_shown_closer else changed, planes)
	return result


## Work out the heights of all corners around some footprints again, each corner once. They follow
## from the planes alone, not from what was there before.
func _shape(result: PackedFloat32Array, changed: Array[Rect2i], planes: Dictionary) -> void:
	if changed.is_empty():
		return
	var bounds := changed[0]
	for footprint: Rect2i in changed:
		bounds = bounds.merge(footprint)
	bounds = bounds.grow(RING)
	var candidates: Array[Rect2i] = []
	for footprint: Rect2i in planes:
		if footprint.grow(RING + 1).intersects(bounds):
			candidates.append(footprint)
	# Always add them up in the same order, so that rounding is the same too.
	candidates.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position < b.position)
	var done := PackedByteArray()
	done.resize(CORNERS * CORNERS)
	for footprint: Rect2i in changed:
		_shape_area(result, _area_around(footprint), planes, candidates, done)


## The same for one area, leaving out the corners that are done and marking the others.
func _shape_area(
		result: PackedFloat32Array, area: Rect2i, planes: Dictionary, candidates: Array[Rect2i],
		done: PackedByteArray) -> void:
	var near: Array[Rect2i] = []
	for footprint: Rect2i in candidates:
		if footprint.grow(RING + 1).intersects(area):
			near.append(footprint)
	var spreads := near.map(_spread_of)
	for y: int in range(area.position.y, area.end.y + 1):
		for x: int in range(area.position.x, area.end.x + 1):
			if done[y * CORNERS + x] == 1:
				continue
			done[y * CORNERS + x] = 1
			var corner := Vector2(x, y)
			var natural := map.heights[y * CORNERS + x]
			var lowest_plane := INF
			var total := 0.0
			var weights := 0.0
			var strongest := 0.0
			for i: int in range(near.size()):
				var footprint := near[i]
				var distance := corner.distance_to(
					corner.clamp(Vector2(footprint.position), Vector2(footprint.end))
				)
				if distance == 0.0:
					# Where buildings of different heights touch, the ground takes the
					# lower one and the higher building's base covers the step.
					lowest_plane = minf(lowest_plane, planes[footprint])
				elif distance < RING and _spreads_to(spreads[i], x, y):
					var weight := 1.0 - distance / RING
					total += planes[footprint] * weight
					weights += weight
					strongest = maxf(strongest, weight)
			var height := natural
			if lowest_plane < INF:
				height = lowest_plane
			elif weights > 0.0 and not _is_at_fixed_ground(x, y):
				height = lerpf(natural, total / weights, strongest)
			result[y * CORNERS + x] = height


## The cells around a building whose ground it can shape: those one gets to from it without
## crossing a cliff or a lake. So a tower on a cliff leaves the ground below alone. Empty if that
## is all of them.
func _spread_of(footprint: Rect2i) -> Dictionary:
	if _spreads.has(footprint):
		return _spreads[footprint]
	var area := _area_around(footprint)
	var result: Dictionary = {}
	var open: Array[Vector2i] = []
	for x: int in range(footprint.position.x, footprint.end.x):
		for y: int in range(footprint.position.y, footprint.end.y):
			result[Vector2i(x, y)] = true
			open.append(Vector2i(x, y))
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if area.has_point(next) and not result.has(next) and not map.type_at(next).keeps_shape:
				result[next] = true
				open.append(next)
	if result.size() == area.get_area():
		result = {}
	_spreads[footprint] = result
	return result


## True if a corner touches one of these cells. See _spread_of.
static func _spreads_to(spread: Dictionary, x: int, y: int) -> bool:
	return (
		spread.is_empty() or spread.has(Vector2i(x, y)) or spread.has(Vector2i(x - 1, y))
		or spread.has(Vector2i(x, y - 1)) or spread.has(Vector2i(x - 1, y - 1)))


## Cliffs and lakes keep their shape.
func _is_at_fixed_ground(x: int, y: int) -> bool:
	for cell: Vector2i in [
		Vector2i(x - 1, y - 1), Vector2i(x, y - 1), Vector2i(x - 1, y), Vector2i(x, y),
	]:
		if BuildGrid.contains(cell) and map.type_at(cell).keeps_shape:
			return true
	return false


## The height at a spot: smooth curves through the corners around it. Where the corners
## of a cell are level, so is all of it. The same as ground_height in
## ground_heights.gdshaderinc, which draws the ground, and as FlowCore::height_in.
static func _height_in(from: PackedFloat32Array, at: Vector3) -> float:
	if from.is_empty():
		return 0.0
	var x := clampf(at.x, 0.0, SIZE - 0.001)
	var y := clampf(at.z, 0.0, SIZE - 0.001)
	var column := int(x)
	var row := int(y)
	var i := row * CORNERS + column
	var height := from[i]
	if (
		height == from[i + 1] and height == from[i + CORNERS]
		and height == from[i + CORNERS + 1]
	):
		return height
	x -= column
	y -= row
	var left := -1 if column > 0 else 0
	var right := 2 if column < SIZE - 1 else 1
	var above := i - CORNERS if row > 0 else i
	var below := i + CORNERS
	var last := below + CORNERS if row < SIZE - 1 else below
	return _curve(
		_curve(from[above + left], from[above], from[above + 1], from[above + right], x),
		_curve(from[i + left], from[i], from[i + 1], from[i + right], x),
		_curve(from[below + left], from[below], from[below + 1], from[below + right], x),
		_curve(from[last + left], from[last], from[last + 1], from[last + right], x),
		y
	)


## A smooth curve from b to c that never goes above or below both.
static func _curve(a: float, b: float, c: float, d: float, part: float) -> float:
	var before := b - a
	var rise := c - b
	var after := d - c
	var first := 2.0 * before * rise / (before + rise) if before * rise > 0.0 else 0.0
	var last := 2.0 * rise * after / (rise + after) if rise * after > 0.0 else 0.0
	return b + part * (
		first + part * (3.0 * rise - 2.0 * first - last + part * (first + last - 2.0 * rise))
	)
