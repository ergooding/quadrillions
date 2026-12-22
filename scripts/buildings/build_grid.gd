## BuildGrid — autoload singleton.
## Owns the 64x64 cell occupancy map. Tracks placed buildings and their health.
## Emits buildings_changed so NavManager can rebake.
extends Node

## Emitted after any building is placed or removed.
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

## Total grid dimensions in cells. Must match the ground plane size.
const GRID_SIZE: int = 64
## One cell = one world unit.
const CELL_SIZE: float = 1.0

# Occupancy: cell -> building_node (Node3D) or null.
# Key is Vector2i grid coordinate.
var _occupied: Dictionary = {}

# Unique-building registry: id -> node
var _unique_placed: Dictionary = {}

# Health tracking: building_node -> current_hp (float)
var _health: Dictionary = {}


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


## True if a cell is on the map and has no building on it.
func is_free(cell: Vector2i) -> bool:
	return contains(cell) and not _occupied.has(cell)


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
	# Bounds check.
	if cell.x < 0 or cell.y < 0:
		return false
	if cell.x + footprint.x > GRID_SIZE or cell.y + footprint.y > GRID_SIZE:
		return false
	# Unique check.
	if data.unique and _unique_placed.has(data.id):
		return false
	# Occupancy check.
	for dx: int in range(footprint.x):
		for dy: int in range(footprint.y):
			if _occupied.has(Vector2i(cell.x + dx, cell.y + dy)):
				return false
	return true


## Register the building in the occupancy map.
## Call AFTER the node is added to the scene tree.
func place_building(cell: Vector2i, footprint: Vector2i, building_node: Node, data: BuildingData) -> void:
	for dx: int in range(footprint.x):
		for dy: int in range(footprint.y):
			_occupied[Vector2i(cell.x + dx, cell.y + dy)] = building_node
	if data.unique:
		_unique_placed[data.id] = building_node
	_health[building_node] = data.max_health
	building_registered.emit(building_node, data, cell)
	buildings_changed.emit()


## Remove a building from the occupancy map by its node reference.
func remove_building(building_node: Node, footprint: Vector2i, data: BuildingData) -> void:
	# Find and clear all cells this node occupies.
	var to_remove: Array = []
	for cell: Vector2i in _occupied:
		if _occupied[cell] == building_node:
			to_remove.append(cell)
	for cell: Vector2i in to_remove:
		_occupied.erase(cell)
	if data.unique:
		_unique_placed.erase(data.id)
	_health.erase(building_node)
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
	remove_building(building_node, data.footprint, data)

	# Notify interested systems (BuildingPlacer, TowerSystem, HordeManager).
	building_destroyed.emit(building_node, data)

	# Deferred free after all signal handlers have run.
	building_node.queue_free()


## Public accessor for the unique-building registry.
## Returns the Node3D for a unique building id, or null if not placed.
func get_unique(id: String) -> Node3D:
	return _unique_placed.get(id, null) as Node3D


## Return the building node at a world position, or null.
func get_building_at_world(world_pos: Vector3) -> Node:
	var cell: Vector2i = world_to_cell(world_pos)
	return _occupied.get(cell, null)


## Every cell with a building on it.
func occupied_cells() -> Array:
	return _occupied.keys()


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


## Reset all state for scene reload. Called by GameOverScreen before
## get_tree().reload_current_scene(). Scene nodes held in dicts will be freed
## by Godot during scene teardown; we just drop references and clear keys.
func reset() -> void:
	_occupied.clear()
	_unique_placed.clear()
	_health.clear()
