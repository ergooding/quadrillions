## NavManager — autoload singleton.
## Keeps the navmesh that the player's units find their way on, and bakes it again
## when buildings change. Enemies don't use it; they follow a FlowField.
##
## The mesh is flat and made straight from the grid: the open ground of the map, with
## the buildings cut out. So units and enemies obey the same walls, gaps and cliffs.
extends Node

## Emitted once a navmesh bake fully completes.
## UnitManager listens here — NOT on buildings_changed — because paths must
## only be recomputed after the new navmesh data actually exists.
signal navmesh_updated

## The live NavigationRegion3D node. Set by main.gd after it creates the node.
var nav_region: NavigationRegion3D = null

## The open ground, as triangles.
var _ground: PackedVector3Array = PackedVector3Array()

## Debounce: avoid queuing multiple bakes in the same frame.
var _bake_pending: bool = false
var _is_baking: bool = false

## Set when a bake is requested while another is still running. Godot rejects
## overlapping bakes, so we bake again as soon as the current one finishes.
var _rebake_needed: bool = false


func _ready() -> void:
	# Wait for BuildGrid to be ready (all autoloads initialize in order).
	BuildGrid.buildings_changed.connect(request_bake)
	# BuildGrid asks for the bake right after this.
	Terrain.opened.connect(func(cells: Array[Vector2i]) -> void:
		for cell: Vector2i in cells:
			_ground.append_array(_rectangle(cell.x, cell.y, cell.x + 1, cell.y + 1)))


## Called by main.gd once it has created the NavigationRegion3D, on a map that
## Terrain has started.
func register_nav_region(region: NavigationRegion3D) -> void:
	nav_region = region
	_ground = _open_ground()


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
	var source := NavigationMeshSourceGeometryData3D.new()
	source.add_faces(_ground, Transform3D.IDENTITY)
	for footprint: Rect2i in BuildGrid.standing_footprints():
		var from := footprint.position
		var to := footprint.end
		source.add_projected_obstruction(PackedVector3Array([
			Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, from.y),
			Vector3(to.x, 0.0, to.y), Vector3(from.x, 0.0, to.y),
		]), -1.0, 2.0, false)
	# This runs on a background thread.
	NavigationServer3D.bake_from_source_geometry_data_async(
		nav_region.navigation_mesh, source, _on_bake_finished.bind(nav_region)
	)


func _on_bake_finished(region: NavigationRegion3D) -> void:
	_is_baking = false
	if _rebake_needed:
		_rebake_needed = false
		request_bake()
	if region != nav_region or not is_instance_valid(region):
		return
	NavigationServer3D.region_set_navigation_mesh(region.get_rid(), region.navigation_mesh)
	# The navigation map only picks up the new mesh on a later physics frame.
	# Announcing it sooner lets units path through walls that were just built.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if nav_region == region:
		navmesh_updated.emit()


## Two triangles for each rectangle of open cells, with as few rectangles as a simple
## search finds.
func _open_ground() -> PackedVector3Array:
	var size := BuildGrid.GRID_SIZE
	var done := PackedByteArray()
	done.resize(size * size)
	var is_open := func(x: int, y: int) -> bool:
		return done[y * size + x] == 0 and not Terrain.is_closed(Vector2i(x, y))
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


## Reset for scene reload. Called by GameRun before
## it changes the scene.
func reset() -> void:
	nav_region = null
	_bake_pending = false
	_rebake_needed = false
