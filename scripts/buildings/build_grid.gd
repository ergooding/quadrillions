## BuildGrid — autoload singleton.
## Owns the map of which cells are taken. Tracks placed buildings and their health.
## Emits buildings_changed so NavManager can rebake.
extends Node

## Emitted after any building is placed or removed, or closed ground has opened.
signal buildings_changed

## Emitted once a building stands on the map, and once it no longer does, for
## whatever reason. The map is already up to date when these fire.
signal building_registered(building_node: Node3D, data: BuildingData, cell: Vector2i)
signal building_unregistered(building_node: Node3D, data: BuildingData)

## Emitted when a building's HP reaches zero.
## The node is already detached from the scene tree when this fires.
signal building_destroyed(building_node: Node3D, data: BuildingData)

## Emitted on every damage application that does NOT destroy the building.
## Carries the node and its current HP after the hit (used by HUD HP bar).
signal building_damaged(building_node: Node3D, current_hp: float)

## A standing building has more or less health than before, for whatever reason.
signal health_changed(building_node: Node3D)

## Emitted when a building starts walking and so leaves its cells, and when it has
## taken cells again. In between it still exists and keeps its health.
signal building_lifted(building_node: Node3D, data: BuildingData)
signal building_settled(building_node: Node3D, data: BuildingData, cell: Vector2i)

## Emitted when buildings have gone into the ground, so that everybody can pass, or have come up
## again. They still have their cells. buildings_changed follows.
signal buildings_lowered(buildings: Array[Node3D], are_down: bool)

## Emitted when a building that is still to be constructed is put down, and when it
## no longer is one, because it was finished or cancelled.
signal site_added(building_node: Node3D, data: BuildingData, cell: Vector2i)
signal site_removed(building_node: Node3D)
## Emitted when a site is going to be another building than before.
signal site_changed(building_node: Node3D, data: BuildingData)

## Emitted when a unit has closed cells by standing on them, or opened them again.
signal stands_changed

## Emitted when a building has become its next level. It never left the map.
signal building_upgraded(building_node: Node3D, old_data: BuildingData, data: BuildingData)

## Emitted when the improvements of a building have changed; see Improvements.
signal building_improved(building_node: Node3D)

## Cells along each side of the map.
const GRID_SIZE: int = 192
## One cell = one world unit.
const CELL_SIZE: float = 1.0

# Occupancy: cell -> building_node (Node3D) or null.
# Key is Vector2i grid coordinate.
var _occupied: Dictionary = {}

## The same by squares of SQUARE cells, to find what is around a spot: Vector2i -> Array of nodes.
const SQUARE: int = 4
var _by_square: Dictionary = {}

# The first cell of every building that stands on the grid: building_node -> Vector2i
var _first_cells: Dictionary = {}

# 1 for every cell where the ground lets nobody pass, such as cliffs. Set by Terrain.
var closed_ground: PackedByteArray = PackedByteArray()

# Unique-building registry: id -> node
var _unique_placed: Dictionary = {}

# Health tracking: building_node -> current_hp (float)
var _health: Dictionary = {}

# What full_health_of each building is: building node -> health
var _full: Dictionary = {}

# Buildings that are walking, so on no cell: building_node -> true
var _walking: Dictionary = {}

# Buildings that are down in the ground: they have their cells, but let everybody pass.
var _lowered: Dictionary = {}

# Cells closed by the player's units: PlayerUnit -> Array[Vector2i], and cell -> PlayerUnit
var _stands: Dictionary = {}
var _stood_on: Dictionary = {}

# Buildings that are not finished, so on no cell either: building_node -> first cell
var _sites: Dictionary = {}
# Map: cell -> the site that has reserved it.
var _reserved: Dictionary = {}


func _ready() -> void:
	Progress.changed.connect(_on_progress_changed)


## Convert a world-space XZ position to grid cell (Vector2i).
## Returns the cell that contains world_pos.
func world_to_cell(world_pos: Vector3) -> Vector2i:
	var gx: int = int(floor(world_pos.x / CELL_SIZE))
	var gy: int = int(floor(world_pos.z / CELL_SIZE))
	return Vector2i(gx, gy)


## Convert grid cell top-left corner to world-space center of the footprint.
## Used for placing building meshes.
func cell_to_world_center(cell: Vector2i, footprint: Vector2i) -> Vector3:
	var wx: float = (cell.x + footprint.x * 0.5) * CELL_SIZE
	var wz: float = (cell.y + footprint.y * 0.5) * CELL_SIZE
	return Vector3(wx, 0.0, wz)


## The cells of a building whose middle is at a world position.
func footprint_at(center: Vector3, footprint: Vector2i) -> Rect2i:
	return Rect2i(
		roundi(center.x / CELL_SIZE - footprint.x * 0.5),
		roundi(center.z / CELL_SIZE - footprint.y * 0.5),
		footprint.x, footprint.y
	)


## True if a cell is on the map.
func contains(cell: Vector2i) -> bool:
	return Rect2i(0, 0, GRID_SIZE, GRID_SIZE).has_point(cell)


## True if one can stand on a cell: it is on the map, on open ground, and has no building on it
## that closes it. For whether something can be built there, see fits.
func is_free(cell: Vector2i) -> bool:
	return is_open_ground(cell) and not is_closed_by_building(cell)


## True if a cell has a building on it that isn't lowered.
func is_closed_by_building(cell: Vector2i) -> bool:
	var building: Node3D = _occupied.get(cell)
	return building != null and not _lowered.has(building)


## True if a cell is on the map and not on a cliff or lake.
func is_open_ground(cell: Vector2i) -> bool:
	return contains(cell) and (
		closed_ground.is_empty() or closed_ground[cell.y * GRID_SIZE + cell.x] == 0
	)


## Let everybody pass cells that the ground closed until now.
func open_ground(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		closed_ground[cell.y * GRID_SIZE + cell.x] = 0
	buildings_changed.emit()


## Every building that stands on the grid, and every one that is walking.
func standing_buildings() -> Array:
	return _first_cells.keys()


## The same, the oldest first, however often it has walked since.
func buildings_by_age() -> Array:
	return _health.keys()


func walking_buildings() -> Array:
	return _walking.keys()


## The cells of every building that stands on the grid.
func standing_footprints() -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for building: Node3D in _first_cells:
		result.append(footprint_of(building))
	return result


## The same, without the ones that are lowered.
func closing_footprints() -> Array[Rect2i]:
	var result: Array[Rect2i] = []
	for building: Node3D in _first_cells:
		if not _lowered.has(building):
			result.append(footprint_of(building))
	return result


## The cells of all that stand, and those of the sites.
func footprints() -> Array[Rect2i]:
	var result := standing_footprints()
	for building: Node3D in _sites:
		result.append(footprint_of(building))
	return result


## The cells of a building that stands, or the ones a site has reserved.
func footprint_of(building: Node3D) -> Rect2i:
	return Rect2i(_first_cells.get(building, _sites.get(building, Vector2i.ZERO)), size_of(building))


## Which way the front of a building looks, see BuildingData.AHEAD.
func facing_of(building: Node3D) -> int:
	return building.get_meta("facing", 0)


## How many cells a building takes up along X and Z, the way it faces.
func size_of(building: Node3D) -> Vector2i:
	return (building.get_meta("building_data") as BuildingData).turned(facing_of(building))


## The free cell closest to a cell, which may be that cell itself.
func nearest_free_cell(cell: Vector2i) -> Vector2i:
	if is_free(cell):
		return cell
	for reach: int in range(1, GRID_SIZE):
		var best := cell
		var best_distance := INF
		var ring := Rect2i(cell, Vector2i.ONE).grow(reach)
		for x: int in range(ring.position.x, ring.end.x):
			for y: int in range(ring.position.y, ring.end.y):
				var at := Vector2i(x, y)
				var distance := (at - cell).length_squared()
				if distance < best_distance and is_free(at):
					best = at
					best_distance = distance
		if best_distance < INF:
			return best
	return cell


## True if the footprint rooted at cell is entirely within bounds and unoccupied.
func can_place(cell: Vector2i, footprint: Vector2i, data: BuildingData) -> bool:
	if data.unique and _unique_placed.has(data.id):
		return false
	return (
		fits(cell, footprint) and not is_walked_on(Rect2(cell, footprint))
		and not is_reserved(Rect2i(cell, footprint))
	)


## True if a building is walking over an area.
func is_walked_on(area: Rect2) -> bool:
	for walking: Node3D in _walking:
		if area.intersects(_area_of(walking)):
			return true
	return false


# ---------------------------------------------------------------------------
# Stands: where units close the natives' way. Only for natives. The player's units walk
# past, and buildings can be put there, so is_free and fits don't count them.
# ---------------------------------------------------------------------------

## Close cells for the natives because a unit stands there.
func take_stand(unit: PlayerUnit, cells: Array[Vector2i]) -> void:
	_erase_stand(unit)
	_stands[unit] = cells
	for cell: Vector2i in cells:
		_stood_on[cell] = unit
	stands_changed.emit()


## Open them again. Does nothing if the unit has none.
func leave_stand(unit: PlayerUnit) -> void:
	if _stands.has(unit):
		_erase_stand(unit)
		stands_changed.emit()


func _erase_stand(unit: PlayerUnit) -> void:
	if not _stands.has(unit):
		return
	_stands.erase(unit)
	for cell: Vector2i in _stood_on.keys():
		if _stood_on[cell] == unit:
			_stood_on.erase(cell)


func has_stand(unit: PlayerUnit) -> bool:
	return _stands.has(unit)


## The unit that closes a cell, or null.
func stand_at(cell: Vector2i) -> PlayerUnit:
	return _stood_on.get(cell)


## All of them, as PlayerUnit -> Array[Vector2i].
func stands() -> Dictionary:
	return _stands


# ---------------------------------------------------------------------------
# Sites
# ---------------------------------------------------------------------------

## Put down a building that is still to be constructed. It reserves its cells but
## doesn't take them, so everything can still pass. Call after the node is added to
## the scene tree.
func add_site(building: Node3D, cell: Vector2i) -> void:
	_sites[building] = cell
	for reserved: Vector2i in _cells_of_site(building):
		_reserved[reserved] = building
	site_added.emit(building, building.get_meta("building_data"), cell)


## Make a site a real building. Check is_site_clear first.
func finish_site(building: Node3D) -> void:
	var data: BuildingData = building.get_meta("building_data")
	var cell: Vector2i = _sites[building]
	_drop_site(building)
	place_building(cell, size_of(building), building, data)


## Let a site become another building with the same footprint.
func change_site(building: Node3D, data: BuildingData) -> void:
	building.set_meta("building_data", data)
	site_changed.emit(building, data)


## Give up a site.
func cancel_site(building: Node3D) -> void:
	_drop_site(building)


func _drop_site(building: Node3D) -> void:
	for reserved: Vector2i in _cells_of_site(building):
		_reserved.erase(reserved)
	_sites.erase(building)
	site_removed.emit(building)


func _cells_of_site(building: Node3D) -> Array[Vector2i]:
	return _cells_in(Rect2i(_sites[building], size_of(building)))


func _cells_in(area: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			result.append(Vector2i(x, y))
	return result


func is_site(building: Node3D) -> bool:
	return _sites.has(building)


## Every site, as building node -> first cell, oldest first.
func sites() -> Dictionary:
	return _sites


## The site that has reserved a cell, or null.
func site_at(cell: Vector2i) -> Node3D:
	return _reserved.get(cell)


## True if a site has reserved any part of an area.
func is_reserved(area: Rect2i) -> bool:
	return _cells_in(area).any(func(cell: Vector2i) -> bool: return _reserved.has(cell))


## True if nothing stands on a site. Only a walking building can get there.
func is_site_clear(building: Node3D) -> bool:
	var cell: Vector2i = _sites[building]
	return fits(cell, size_of(building)) and not is_walked_on(Rect2(cell, size_of(building)))


## True if a footprint is on the map and all its cells are free, or taken by the
## building to ignore.
func fits(cell: Vector2i, footprint: Vector2i, ignored: Node3D = null) -> bool:
	if not Rect2i(0, 0, GRID_SIZE, GRID_SIZE).encloses(Rect2i(cell, footprint)):
		return false
	for dx: int in range(footprint.x):
		for dy: int in range(footprint.y):
			if not is_open_ground(cell + Vector2i(dx, dy)):
				return false
			var standing: Node3D = _occupied.get(cell + Vector2i(dx, dy))
			if standing != null and standing != ignored:
				return false
	return true


## Register the building in the occupancy map.
## Call AFTER the node is added to the scene tree.
func place_building(cell: Vector2i, footprint: Vector2i, building_node: Node, data: BuildingData) -> void:
	for dx: int in range(footprint.x):
		for dy: int in range(footprint.y):
			_occupy(Vector2i(cell.x + dx, cell.y + dy), building_node)
	_first_cells[building_node] = cell
	if data.unique:
		_unique_placed[data.id] = building_node
	_full[building_node] = _full_health_now(building_node)
	_health[building_node] = _full[building_node]
	_feel_neighbors(Rect2i(cell, footprint))
	building_registered.emit(building_node, data, cell)
	buildings_changed.emit()


## Something may have made buildings stronger or weaker. They keep the share they had left.
func _on_progress_changed() -> void:
	for building: Node3D in _health:
		_change_full(building)


func _change_full(building: Node3D) -> void:
	var now := _full_health_now(building)
	if now != _full[building]:
		_health[building] *= now / _full[building]
		_full[building] = now


## The health that a standing building has when nothing is broken. Its neighbors can make it more
## than that of its type; see Masonry.
func full_health_of(building: Node3D) -> float:
	return _full.get(building, (building.get_meta("building_data") as BuildingData).full_health())


func _full_health_now(building: Node3D) -> float:
	var data: BuildingData = building.get_meta("building_data")
	if is_walking(building):
		return data.full_health()
	return Masonry.full_health(data, footprint_of(building), type_at)


## The type of the building on a cell, or null.
func type_at(cell: Vector2i) -> BuildingData:
	var building := get_building(cell)
	return building.get_meta("building_data") if building != null else null


## True for one that natives take for a part of the maze, so that they don't go for it: a wall, what
## joined one, or what they have a reason to spare.
func is_spared(building: Node3D) -> bool:
	var data: BuildingData = building.get_meta("building_data")
	return data.lure() < 0.0 or JoinAbility.of(data) != null and not is_walking(building) and (
		Masonry.joined_wall(footprint_of(building), type_at) != null)


## Something on an area came, went or changed, which may matter for those near it.
func _feel_neighbors(area: Rect2i) -> void:
	var near: Dictionary = {}
	for cell: Vector2i in Masonry.cells_around(area) + Masonry.cells_around(area.grow(1)):
		if _occupied.has(cell):
			near[_occupied[cell]] = true
	for building: Node3D in near:
		if _health.has(building) and Masonry.matters_for(building.get_meta("building_data")):
			_change_full(building)


## Make a building its next level, with the same footprint. It keeps the damage it
## has taken. What goes on top of another, or comes off it, can be much weaker, so it keeps the
## share of its health instead.
func upgrade_building(building: Node3D, data: BuildingData) -> void:
	var old_data: BuildingData = building.get_meta("building_data")
	building.set_meta("building_data", data)
	var before: float = _full[building]
	_full[building] = _full_health_now(building)
	if old_data.can_carry.has(data) or data.can_carry.has(old_data):
		_health[building] *= _full[building] / before
	else:
		_health[building] += _full[building] - before
	if not is_walking(building):
		_feel_neighbors(footprint_of(building))
	building_upgraded.emit(building, old_data, data)
	health_changed.emit(building)


## Take a building off its cells because it starts walking.
func lift_building(building: Node3D) -> void:
	var area := footprint_of(building)
	_clear_cells(building)
	_walking[building] = true
	_feel_neighbors(area)
	building_lifted.emit(building, building.get_meta("building_data"))
	buildings_changed.emit()


## Put a walking building back on the grid. The cells must be free.
func settle_building(building: Node3D, cell: Vector2i) -> void:
	var data: BuildingData = building.get_meta("building_data")
	_walking.erase(building)
	var size := size_of(building)
	for dx: int in range(size.x):
		for dy: int in range(size.y):
			_occupy(cell + Vector2i(dx, dy), building)
	_first_cells[building] = cell
	building.position = cell_to_world_center(cell, size)
	_feel_neighbors(Rect2i(cell, size))
	building_settled.emit(building, data, cell)
	buildings_changed.emit()


## Let buildings into the ground, or have them come up again. Lowering decides when.
func set_lowered(buildings: Array[Node3D], are_down: bool) -> void:
	for building: Node3D in buildings:
		if are_down:
			_lowered[building] = true
		else:
			_lowered.erase(building)
	buildings_lowered.emit(buildings, are_down)
	buildings_changed.emit()


func is_lowered(building: Node3D) -> bool:
	return _lowered.has(building)


## All that are lowered, as building -> true.
func lowered_buildings() -> Dictionary:
	return _lowered


func is_walking(building: Node3D) -> bool:
	return _walking.has(building)


## How far a spot on the ground is from the edge of a building.
func distance_to_building(building: Node3D, at: Vector3) -> float:
	var area := _area_of(building)
	var spot := Vector2(at.x, at.z)
	return spot.distance_to(spot.clamp(area.position, area.end))


## The spot of a building that is closest to a spot on the ground.
func closest_spot(building: Node3D, at: Vector3) -> Vector3:
	var area := _area_of(building)
	var spot := Vector2(at.x, at.z).clamp(area.position, area.end)
	return Vector3(spot.x, 0.0, spot.y)


## The number of the cell of a building that is closest to a spot, row by row over the map, or -1
## for one that walks.
func nearest_cell_of(building: Node3D, from: Vector3) -> int:
	if is_walking(building):
		return -1
	var area := footprint_of(building)
	var cell := world_to_cell(closest_spot(building, from)).clamp(area.position, area.end - Vector2i.ONE)
	return cell.y * GRID_SIZE + cell.x


## The buildings with any part within a distance of a spot, walking ones included. Lowered ones
## are out of harm's way, so they only count if asked for.
func buildings_around(
		at: Vector3, distance: float, with_lowered: bool = false) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var last := Vector2i.ONE * (GRID_SIZE - 1)
	var from := world_to_cell(at - Vector3(distance, 0.0, distance)).clamp(Vector2i.ZERO, last)
	var to := world_to_cell(at + Vector3(distance, 0.0, distance)).clamp(Vector2i.ZERO, last)
	for x: int in range(from.x / SQUARE, to.x / SQUARE + 1):
		for y: int in range(from.y / SQUARE, to.y / SQUARE + 1):
			for building: Node3D in _by_square.get(Vector2i(x, y), []):
				if distance_to_building(building, at) <= distance and building not in result and (
					with_lowered or not _lowered.has(building)
				):
					result.append(building)
	for walking: Node3D in _walking:
		if distance_to_building(walking, at) <= distance:
			result.append(walking)
	return result


## The nearest building within a distance of a spot, lowered or not, or null.
func nearest_building(at: Vector3, distance: float) -> Node3D:
	var nearest: Node3D = null
	var nearest_distance := INF
	for building: Node3D in buildings_around(at, distance, true):
		var away := distance_to_building(building, at)
		if away < nearest_distance:
			nearest_distance = away
			nearest = building
	return nearest


## The ground a building covers, also while it is between cells.
func _area_of(building: Node3D) -> Rect2:
	var size := Vector2(size_of(building))
	return Rect2(Vector2(building.position.x, building.position.z) - size * 0.5, size)


func _occupy(cell: Vector2i, building: Node3D) -> void:
	_occupied[cell] = building
	var square := cell / SQUARE
	if not _by_square.has(square):
		_by_square[square] = []
	if building not in _by_square[square]:
		_by_square[square].append(building)


func _clear_cells(building_node: Node) -> void:
	var to_remove: Array = []
	for cell: Vector2i in _occupied:
		if _occupied[cell] == building_node:
			to_remove.append(cell)
	for cell: Vector2i in to_remove:
		_occupied.erase(cell)
		_by_square[cell / SQUARE].erase(building_node)
	_first_cells.erase(building_node)


## Remove a building from the occupancy map by its node reference.
func remove_building(building_node: Node, footprint: Vector2i, data: BuildingData) -> void:
	var area := footprint_of(building_node)
	var stood := not is_walking(building_node)
	_clear_cells(building_node)
	_walking.erase(building_node)
	_lowered.erase(building_node)
	if data.unique:
		_unique_placed.erase(data.id)
	_health.erase(building_node)
	_full.erase(building_node)
	if stood:
		_feel_neighbors(area)
	building_unregistered.emit(building_node, data)
	buildings_changed.emit()


## Apply damage to a building node. On death: detaches from tree (BEFORE emitting
## buildings_changed per reviewer fix #3), clears occupancy, emits building_destroyed,
## then queues the node for deletion. No refund on horde kills.
func damage_building(building_node: Node3D, amount: float) -> void:
	if not _health.has(building_node):
		return
	_health[building_node] -= amount
	if _health[building_node] > 0.0:
		building_damaged.emit(building_node, _health[building_node])
		health_changed.emit(building_node)
		return
	# HP is at or below zero — building is destroyed.

	# Retrieve data from node metadata set in BuildingPlacer.build_node.
	var data: BuildingData = building_node.get_meta("building_data") as BuildingData
	if data == null:
		push_warning("BuildGrid.damage_building: node has no building_data meta")
		return

	# --- Reviewer fix #3 pattern: detach BEFORE emitting buildings_changed ---
	if building_node.get_parent() != null:
		building_node.get_parent().remove_child(building_node)

	# Emits buildings_changed so NavManager rebakes (and navmesh_updated fires).
	remove_building(building_node, size_of(building_node), data)

	# Notify interested systems (BuildingPlacer, TowerSystem, HordeManager).
	building_destroyed.emit(building_node, data)

	# Deferred free after all signal handlers have run.
	building_node.queue_free()


## Give a standing building some health back, up to all it had.
func mend_building(building_node: Node3D, amount: float) -> void:
	if _health.has(building_node):
		_health[building_node] = minf(_health[building_node] + amount, _full[building_node])
		health_changed.emit(building_node)


## Public accessor for the unique-building registry.
## Returns the Node3D for a unique building id, or null if not placed.
func get_unique(id: String) -> Node3D:
	return _unique_placed.get(id, null) as Node3D


## Return the building node at a world position, or null.
func get_building_at_world(world_pos: Vector3) -> Node:
	var cell: Vector2i = world_to_cell(world_pos)
	return _occupied.get(cell, null)


## Every cell with a building on it, lowered ones included.
func occupied_cells() -> Array:
	return _occupied.keys()


## Every cell that a building closes. Whatever finds ways asks for these.
func closed_cells() -> Array:
	if _lowered.is_empty():
		return _occupied.keys()
	return _occupied.keys().filter(is_closed_by_building)


## The building on a cell, or null.
func get_building(cell: Vector2i) -> Node3D:
	return _occupied.get(cell, null) as Node3D


func is_occupied(cell: Vector2i) -> bool:
	return _occupied.has(cell)


## True if a unique building of this id has been placed.
func is_unique_placed(id: String) -> bool:
	return _unique_placed.has(id)


## Returns the current HP of building_node, or -1.0 if not tracked.
func get_health(building_node: Node3D) -> float:
	return _health.get(building_node, -1.0)


## Set the health of a standing building, for one that is put back as it was.
func restore_health(building_node: Node3D, hp: float) -> void:
	_health[building_node] = hp
	health_changed.emit(building_node)


## Reset all state for scene reload. Called by GameRun before
## it changes the scene. Scene nodes held in dicts will be freed
## by Godot during scene teardown; we just drop references and clear keys.
func reset() -> void:
	_occupied.clear()
	_by_square.clear()
	_unique_placed.clear()
	_health.clear()
	_full.clear()
	_walking.clear()
	_lowered.clear()
	_stands.clear()
	_stood_on.clear()
	_sites.clear()
	_reserved.clear()
	_first_cells.clear()
	closed_ground = PackedByteArray()
