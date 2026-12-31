## NavManager — autoload singleton.
## Keeps the navmesh that the player's units find their way on, and bakes it again
## when buildings change. Enemies don't use it; they follow a FlowField.
##
## The mesh is flat and made straight from the grid: the open ground of the map, with
## the buildings cut out. So units and enemies obey the same walls, gaps and cliffs. A second one
## has the shallow water too, for units on foot, as natives don't wade. Whoever can't use these,
## because they are wider or climb, gets a WayGrid instead: see Travel.
extends Node

## Emitted once a navmesh bake fully completes.
## UnitManager listens here — NOT on buildings_changed — because paths must
## only be recomputed after the new navmesh data actually exists.
signal navmesh_updated

## A way ends closer than this to where it leads if it gets there.
const CLOSE: float = 0.3
## Close enough to a building to do something with it, such as the end of a way to its middle.
const NEAR: float = 3.0
## Room to leave to walls when somebody leaves its way.
const WALL_ROOM: float = 0.25
## A ride counts as much as walking this far, with the wait.
const RIDE_COST: float = 9.0
## How far apart the spots on a way are that are looked at for water, in cells.
const LOOK_STEP: float = 0.5
## Those on foot. How deep they wade decides which water is shallow.
const FOOT: Travel = preload("res://resources/travel/foot.tres")

## The elevators that work now. Elevators keeps this list.
var lifts: Array[Lift] = []

var _grids: Dictionary = {}   # id of a Travel -> WayGrid

## The live NavigationRegion3D node. Set by main.gd after it creates the node.
var nav_region: NavigationRegion3D = null

## Which ground hangs together on the navmesh that is in use. Null until there is one.
var _areas: OpenAreas = null

## The open ground, as triangles.
var _ground: PackedVector3Array = PackedVector3Array()

## The same for those who wade, all empty on a map without shallow water. 1 for each shallow cell.
var _shallows: PackedByteArray = PackedByteArray()
var _wading_ground: PackedVector3Array = PackedVector3Array()
var _wading_mesh: NavigationMesh = null
var _wading_map: RID = RID()
var _wading_region: RID = RID()
var _wading_areas: OpenAreas = null

## Debounce: avoid queuing multiple bakes in the same frame.
var _bake_pending: bool = false
var _is_baking: bool = false
var _bakes_left: int = 0
var _bake_started: int = 0

## Set when a bake is requested while another is still running. Godot rejects
## overlapping bakes, so we bake again as soon as the current one finishes.
var _rebake_needed: bool = false


func _ready() -> void:
	# Wait for BuildGrid to be ready (all autoloads initialize in order).
	BuildGrid.buildings_changed.connect(request_bake)
	BuildGrid.buildings_changed.connect(func() -> void:
		for grid: WayGrid in _grids.values():
			grid.follow_buildings())
	# BuildGrid asks for the bake right after this.
	Terrain.opened.connect(func(cells: Array[Vector2i]) -> void:
		for cell: Vector2i in cells:
			_ground.append_array(_rectangle(cell.x, cell.y, cell.x + 1, cell.y + 1))
			_wading_ground.append_array(_rectangle(cell.x, cell.y, cell.x + 1, cell.y + 1))
		for grid: WayGrid in _grids.values():
			grid.open(cells))


## Called by main.gd once it has created the NavigationRegion3D, on a map that
## Terrain has started.
func register_nav_region(region: NavigationRegion3D) -> void:
	nav_region = region
	_areas = null
	_grids.clear()
	_ground = _open_ground(Terrain.is_closed)
	_forget_wading()
	_find_shallows()


## Make what those who wade need, if there is any shallow water.
func _find_shallows() -> void:
	var size := BuildGrid.GRID_SIZE
	_shallows.resize(size * size)
	_shallows.fill(0)
	var water := Terrain.map.water_cells()
	for i: int in range(water.size()):
		var cell := Vector2i(i % size, i / size)
		if water[i] == 1 and FOOT.pace_on(cell) > 0.0:
			_shallows[i] = 1
	if not _shallows.has(1):
		return
	_wading_ground = _open_ground(func(cell: Vector2i) -> bool:
		return Terrain.is_closed(cell) and not is_shallow(cell))
	_wading_mesh = nav_region.navigation_mesh.duplicate()
	_wading_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_wading_map, _wading_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(_wading_map, _wading_mesh.cell_height)
	NavigationServer3D.map_set_active(_wading_map, true)
	_wading_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_wading_region, _wading_map)


func _forget_wading() -> void:
	for what: RID in [_wading_region, _wading_map]:
		if what.is_valid():
			NavigationServer3D.free_rid(what)
	_wading_region = RID()
	_wading_map = RID()
	_wading_mesh = null
	_wading_areas = null
	_shallows.clear()
	_wading_ground.clear()


## True for water that units can wade through.
func is_shallow(cell: Vector2i) -> bool:
	return (
		BuildGrid.contains(cell) and not _shallows.is_empty()
		and _shallows[cell.y * BuildGrid.GRID_SIZE + cell.x] == 1)


## True if somebody who travels in some way can be on a cell for a moment, also in water. Where
## they can stay is what BuildGrid.is_free says. For those one cell wide.
func is_open_to(cell: Vector2i, travel: Travel) -> bool:
	return BuildGrid.is_free(cell) or (travel != null and travel.wades > 0.0 and is_shallow(cell))


## Trigger a navmesh bake. Debounced to one bake per frame.
func request_bake() -> void:
	if _bake_pending or nav_region == null:
		return
	_bake_pending = true
	_do_bake.call_deferred()


func _do_bake() -> void:
	_bake_pending = false
	if nav_region == null:
		return
	if _is_baking:
		_rebake_needed = true
		return
	_is_baking = true
	_bake_started = Telemetry.now()
	var source := NavigationMeshSourceGeometryData3D.new()
	source.add_faces(_ground, Transform3D.IDENTITY)
	var wading_source := NavigationMeshSourceGeometryData3D.new()
	if _wading_mesh != null:
		wading_source.add_faces(_wading_ground, Transform3D.IDENTITY)
	var closed := BuildGrid.closed_ground.duplicate()
	closed.resize(BuildGrid.GRID_SIZE * BuildGrid.GRID_SIZE)   # it may still be empty
	for footprint: Rect2i in BuildGrid.closing_footprints():
		var from := footprint.position
		var to := footprint.end
		var outline := PackedVector3Array([
			Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, from.y),
			Vector3(to.x, 0.0, to.y), Vector3(from.x, 0.0, to.y),
		])
		source.add_projected_obstruction(outline, -1.0, 2.0, false)
		if _wading_mesh != null:
			wading_source.add_projected_obstruction(outline, -1.0, 2.0, false)
		for y: int in range(from.y, to.y):
			for x: int in range(from.x, to.x):
				closed[y * BuildGrid.GRID_SIZE + x] = 1
	var areas := OpenAreas.new(closed, BuildGrid.GRID_SIZE)
	var wading_areas: OpenAreas = null
	if _wading_mesh != null:
		var at := _shallows.find(1)
		while at != -1:
			closed[at] = 0
			at = _shallows.find(1, at + 1)
		wading_areas = OpenAreas.new(closed, BuildGrid.GRID_SIZE)
	# These run on background threads.
	var on_finished := _on_bake_finished.bind(nav_region, areas, wading_areas)
	_bakes_left = 1 if _wading_mesh == null else 2
	NavigationServer3D.bake_from_source_geometry_data_async(
		nav_region.navigation_mesh, source, on_finished)
	if _wading_mesh != null:
		NavigationServer3D.bake_from_source_geometry_data_async(
			_wading_mesh, wading_source, on_finished)


## The region has no type here: it may be freed by now, if the player left the run meanwhile, and
## Godot doesn't call a function at all with something freed for a typed argument.
func _on_bake_finished(region: Variant, areas: OpenAreas, wading_areas: OpenAreas) -> void:
	_bakes_left -= 1
	if _bakes_left > 0:
		return
	_is_baking = false
	Telemetry.note("navmesh, in the background", _bake_started)
	if _rebake_needed:
		_rebake_needed = false
		request_bake()
	if not is_instance_valid(region) or region != nav_region:
		return
	NavigationServer3D.region_set_navigation_mesh(region.get_rid(), region.navigation_mesh)
	# The navigation map only picks up the new mesh on a later physics frame.
	# Announcing it sooner lets units path through walls that were just built.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if nav_region != region:
		return
	if wading_areas != null:
		# Taking one up is most of the work in a frame, so they take turns.
		NavigationServer3D.region_set_navigation_mesh(_wading_region, _wading_mesh)
		await get_tree().physics_frame
		await get_tree().physics_frame
	if nav_region == region:
		_areas = areas
		_wading_areas = wading_areas
		navmesh_updated.emit()


## Two triangles for each rectangle of open cells, with as few rectangles as a simple
## search finds.
func _open_ground(is_closed: Callable) -> PackedVector3Array:
	var size := BuildGrid.GRID_SIZE
	var done := PackedByteArray()
	done.resize(size * size)
	var is_open := func(x: int, y: int) -> bool:
		return done[y * size + x] == 0 and not is_closed.call(Vector2i(x, y))
	var result := PackedVector3Array()
	for y: int in range(size):
		for x: int in range(size):
			if not is_open.call(x, y):
				continue
			var end_x := x + 1
			while end_x < size and is_open.call(end_x, y):
				end_x += 1
			var end_y := y + 1
			while end_y < size and range(x, end_x).all(is_open.bind(end_y)):
				end_y += 1
			for row: int in range(y, end_y):
				for column: int in range(x, end_x):
					done[row * size + column] = 1
			result.append_array(_rectangle(x, y, end_x, end_y))
	return result


static func _rectangle(x: int, y: int, end_x: int, end_y: int) -> PackedVector3Array:
	var a := Vector3(x, 0.0, y)
	var b := Vector3(end_x, 0.0, y)
	var c := Vector3(end_x, 0.0, end_y)
	var d := Vector3(x, 0.0, end_y)
	return PackedVector3Array([a, b, c, a, c, d])


## The way from one spot to another for those who travel in some way, or as close as one gets.
## Null travels on foot. It may lead over elevators: a stretch from one end of a Lift to the
## other is a ride. Empty while there is no navmesh yet. around are circles that it may not enter,
## with their size in y. Only those who are wider than a cell go around them.
func find_path(
	from: Vector3, to: Vector3, travel: Travel = null,
	around: PackedVector3Array = PackedVector3Array()
) -> PackedVector3Array:
	var direct := _find_walk(from, to, travel, around)
	if lifts.is_empty() or (travel != null and not travel.rides) or (direct.is_empty() and from.distance_to(to) > CLOSE):
		return direct
	return _with_lifts(from, to, travel, direct)


## The same without elevators, for natives, who can't use them.
func find_path_on_foot(from: Vector3, to: Vector3) -> PackedVector3Array:
	return _find_walk(from, to, null)


func _find_walk(
	from: Vector3, to: Vector3, travel: Travel, around: PackedVector3Array = PackedVector3Array()
) -> PackedVector3Array:
	if nav_region == null:
		return PackedVector3Array()
	if travel != null and not travel.is_plain():
		return _grid_for(travel).find_path(from, to, around)
	if not _wades(travel):
		return _find_on_foot(from, to, false)
	var wading := _find_on_foot(from, to, true)
	var in_water := _length_in_water(from, wading)
	if in_water == 0.0:
		return wading
	if is_shallow(BuildGrid.world_to_cell(wading[-1])):
		# It ends as close as one gets to a spot that can't be reached. Nobody stays in water.
		to = BuildGrid.cell_to_world_center(
			BuildGrid.nearest_free_cell(BuildGrid.world_to_cell(wading[-1])), Vector2i.ONE)
		wading = _find_on_foot(from, to, true)
		in_water = _length_in_water(from, wading)
	if is_shallow(BuildGrid.world_to_cell(from)):
		return wading
	# Around the water, if that is as quick.
	var past_water := _find_on_foot(from, to, false)
	if past_water.is_empty() or past_water[-1].distance_to(wading[-1]) > CLOSE:
		return wading
	var slower: float = 1.0 / travel.pace_on(_first_in_water(from, wading)) - 1.0
	var is_quicker := _length_of(from, wading) + in_water * slower < _length_of(from, past_water)
	return wading if is_quicker else past_water


## True for those on foot who can go through shallow water, where there is any.
func _wades(travel: Travel) -> bool:
	return travel != null and travel.wades > 0.0 and _wading_map.is_valid()


## How much of a way leads through water.
func _length_in_water(from: Vector3, path: PackedVector3Array) -> float:
	var result := 0.0
	for point: Vector3 in path:
		var length := from.distance_to(point)
		var steps := ceili(length / LOOK_STEP)
		for i: int in range(steps):
			if is_shallow(BuildGrid.world_to_cell(from.lerp(point, (i + 0.5) / steps))):
				result += length / steps
		from = point
	return result


func _first_in_water(from: Vector3, path: PackedVector3Array) -> Vector2i:
	for point: Vector3 in path:
		var steps := ceili(from.distance_to(point) / LOOK_STEP)
		for i: int in range(steps):
			var cell := BuildGrid.world_to_cell(from.lerp(point, (i + 0.5) / steps))
			if is_shallow(cell):
				return cell
		from = point
	return BuildGrid.world_to_cell(from)


## The shortest way over one of the two navmeshes.
func _find_on_foot(from: Vector3, to: Vector3, wading: bool) -> PackedVector3Array:
	var map := _wading_map if wading else nav_region.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return PackedVector3Array()   # the run has only just started
	# A building may have been placed on top of who is asking. Step out of it first.
	var start := standable(from, FOOT if wading else null)
	# If there is no way, go to where it would end. Searching for one goes over the whole map.
	var areas := _wading_areas if wading else _areas
	if areas != null:
		var area := areas.area_at(BuildGrid.world_to_cell(start))
		var goal := areas.area_at(BuildGrid.world_to_cell(to))
		if area != OpenAreas.NONE and area != goal:
			to = areas.nearest_in(area, to)
	var path := NavigationServer3D.map_get_path(map, start, to, true)
	for i: int in range(path.size()):
		path[i].y = 0.0
	if start != from:
		path.insert(0, start)
	return path


## False if somebody certainly can't get so close to a rectangle of cells, also not over elevators.
## It takes far less time than find_path. True can still mean that there is no way, and always is
## the answer for those who don't travel like people on foot.
func may_reach(from: Vector3, cells: Rect2i, reach: float, travel: Travel = null) -> bool:
	var areas := _wading_areas if _wades(travel) else _areas
	if areas == null or (travel != null and not travel.is_plain()):
		return true
	var own := areas.area_at(BuildGrid.world_to_cell(standable(from, travel)))
	if own == OpenAreas.NONE:
		return true
	var within := {own: true}
	var has_grown := travel == null or travel.rides
	while has_grown:
		has_grown = false
		for lift: Lift in lifts:
			var foot := areas.area_at(BuildGrid.world_to_cell(lift.foot))
			var head := areas.area_at(BuildGrid.world_to_cell(lift.head))
			if foot == OpenAreas.NONE or head == OpenAreas.NONE:
				continue   # it stands where the navmesh doesn't know it yet
			if within.has(foot) != within.has(head):
				within[foot] = true
				within[head] = true
				has_grown = true
	var around := cells.grow(ceili(reach))
	for y: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			var gap := Vector2(
				maxi(maxi(cells.position.x - x - 1, x - cells.end.x), 0),
				maxi(maxi(cells.position.y - y - 1, y - cells.end.y), 0))
			if gap.length() <= reach and within.has(areas.area_at(Vector2i(x, y))):
				return true
	return false


func _grid_for(travel: Travel) -> WayGrid:
	# A group from an older saved game may not wade yet.
	var id := travel.id if travel.wades > 0.0 else travel.id + ", dry"
	if not _grids.has(id):
		_grids[id] = WayGrid.new(travel)
	return _grids[id]


## The best way over any number of elevators, or the direct one if that is as good. It goes
## from end to end of them, always on from the one that is reached first.
func _with_lifts(
		from: Vector3, to: Vector3, travel: Travel, direct: PackedVector3Array) -> PackedVector3Array:
	var best := direct
	var best_gap := from.distance_to(to) if direct.is_empty() else direct[-1].distance_to(to)
	var best_length := _length_of(from, direct)
	var reached: Dictionary = {}   # Vector2i(lift, end) -> [length, path], still to go on from
	var done: Dictionary = {}
	var serving := lifts.map(func(lift: Lift) -> bool: return lift.serves(travel))
	for i: int in range(lifts.size()):
		if not serving[i]:
			continue
		for end: int in range(2):
			var on := lifts[i].spot(end == 1, travel)
			var off := lifts[i].spot(end == 0, travel)
			# Not even in a straight line would it be shorter.
			if best_gap < NEAR and best_length <= (
				from.distance_to(on) + RIDE_COST + off.distance_to(to)
			):
				continue
			var leg := _find_walk(from, on, travel)
			if (leg.is_empty() and from.distance_to(on) > CLOSE) or (
				not leg.is_empty() and leg[-1].distance_to(on) > CLOSE
			):
				continue
			if leg.is_empty() or leg[-1] != on:
				leg.append(on)
			reached[Vector2i(i, end)] = [_length_of(from, leg), leg]
	while not reached.is_empty():
		var next: Vector2i = reached.keys()[0]
		for end: Vector2i in reached:
			if reached[end][0] < reached[next][0]:
				next = end
		var length: float = reached[next][0] + RIDE_COST
		var path: PackedVector3Array = reached[next][1].duplicate()
		reached.erase(next)
		done[next] = true
		var off := lifts[next.x].spot(next.y == 0, travel)
		path.append(off)
		var last_leg := _find_walk(off, to, travel)
		var gap := off.distance_to(to) if last_leg.is_empty() else last_leg[-1].distance_to(to)
		var whole := length + _length_of(off, last_leg)
		if gap < best_gap - CLOSE or (gap < best_gap + CLOSE and whole < best_length):
			best = path.duplicate()
			best.append_array(last_leg)
			best_gap = gap
			best_length = whole
		for i: int in range(lifts.size()):
			for end: int in range(2):
				var other := Vector2i(i, end)
				if i == next.x or done.has(other) or not serving[i]:
					continue
				var on := lifts[i].spot(end == 1, travel)
				if best_gap < NEAR and length + off.distance_to(on) >= best_length:
					continue
				var leg := _find_walk(off, on, travel)
				if leg.is_empty() or leg[-1].distance_to(on) > CLOSE:
					continue
				var so_far := length + _length_of(off, leg)
				if not reached.has(other) or so_far < reached[other][0]:
					var way := path.duplicate()
					way.append_array(leg)
					way.append(on)
					reached[other] = [so_far, way]
	return best


static func _length_of(from: Vector3, path: PackedVector3Array) -> float:
	var result := 0.0
	for point: Vector3 in path:
		result += from.distance_to(point)
		from = point
	return result


## The elevator that a stretch of a way is a ride on, or null.
func lift_between(from: Vector3, to: Vector3) -> Lift:
	for lift: Lift in lifts:
		for ends: Array in _ends_of(lift):
			if (
				(from.is_equal_approx(ends[0]) and to.is_equal_approx(ends[1]))
				or (from.is_equal_approx(ends[1]) and to.is_equal_approx(ends[0]))
			):
				return lift
	return null


## Where the ways of everybody who has asked so far get on and off an elevator.
func _ends_of(lift: Lift) -> Array[Array]:
	var result: Array[Array] = [[lift.foot, lift.head]]
	for grid: WayGrid in _grids.values():
		result.append([grid.standable(lift.foot), grid.standable(lift.head)])
	return result


## A spot, or the middle of the nearest free cell if a building is there. For those who travel
## in some way, one with enough room.
func standable(at: Vector3, travel: Travel = null) -> Vector3:
	if travel != null and not travel.is_plain():
		return _grid_for(travel).standable(at)
	var cell := BuildGrid.world_to_cell(at)
	if is_open_to(cell, travel):
		return at
	return BuildGrid.cell_to_world_center(BuildGrid.nearest_free_cell(cell), Vector2i.ONE)


## True if somebody can go straight from one spot to another, with the room to walls that the
## navmesh keeps too. For short side steps: a way comes from find_path.
func is_open_line(from: Vector3, to: Vector3, travel: Travel = null) -> bool:
	if travel != null and not travel.is_plain():
		return _grid_for(travel).is_open_line(from, to)
	var steps := ceili(from.distance_to(to) / WALL_ROOM)
	for i: int in range(steps + 1):
		var at := from.lerp(to, float(i) / maxi(steps, 1))
		for corner: Vector3 in [
			Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)
		]:
			if not is_open_to(BuildGrid.world_to_cell(at + corner * WALL_ROOM), travel):
				return false
	return true


## Reset for scene reload. Called by GameRun before
## it changes the scene.
func reset() -> void:
	nav_region = null
	_areas = null
	_forget_wading()
	lifts.clear()
	_grids.clear()
	_bake_pending = false
	_rebake_needed = false
