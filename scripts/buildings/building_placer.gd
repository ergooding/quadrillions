## BuildingPlacer — attached to the main scene.
## Manages the ghost preview mesh, raycasting to the ground plane,
## left-click placement, right-click / Esc cancel, and Delete removal.
## Also handles wall drag-to-place (single-axis line of walls on mouse drag).
class_name BuildingPlacer
extends Node

## Emitted when a building is successfully placed.
signal building_placed(building_node: Node3D, data: BuildingData, cell: Vector2i)
## Emitted when a building is removed.
signal building_removed(building_node: Node3D, data: BuildingData)
## Emitted when active placement is cancelled (Esc or right-click).
signal placement_cancelled
## Emitted when the player clicks a spot where the building can't go, with a
## sentence saying why.
signal placement_refused(reason: String)

# Injected by main.gd.
var camera: Camera3D = null
var ground_plane: Plane = Plane(Vector3.UP, 0.0)
var buildings_parent: Node3D = null

# Active placement state.
var _active_data: BuildingData = null
var _ghost: MeshInstance3D = null
var _ghost_cell: Vector2i = Vector2i(-1, -1)
var _ghost_valid: bool = false

# Materials reused across all ghosts.
var _mat_valid: StandardMaterial3D = null
var _mat_invalid: StandardMaterial3D = null

# Wall drag state.
var _drag_start_cell: Vector2i = Vector2i(-1, -1)
var _is_dragging: bool = false

# Hovered building node for Delete key.
var _hovered_building: Node3D = null
## Set by main.gd. Delete removes this when no building is hovered.
var selected_building: Node3D = null

# Map: building_node -> BuildingData, used for removal.
var _placed_data: Dictionary = {}
# Map: building_node -> grid origin cell.
var _placed_cell: Dictionary = {}


func _ready() -> void:
	_mat_valid = StandardMaterial3D.new()
	_mat_valid.albedo_color = Color(0.0, 1.0, 0.0, 0.45)
	_mat_valid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_valid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_mat_invalid = StandardMaterial3D.new()
	_mat_invalid.albedo_color = Color(1.0, 0.0, 0.0, 0.45)
	_mat_invalid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_invalid.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Clean up placer state when a building is destroyed by the horde.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)


## Begin placement mode for a building type.
func start_placement(data: BuildingData) -> void:
	cancel_placement()
	_active_data = data
	_ghost = _make_ghost_mesh(data)
	if buildings_parent:
		buildings_parent.add_child(_ghost)
	else:
		get_tree().root.add_child(_ghost)


func is_placing() -> bool:
	return _active_data != null


## The building type being placed, or null.
func get_active_data() -> BuildingData:
	return _active_data


## Cancel active placement without placing anything.
func cancel_placement() -> void:
	var was_active := _active_data != null
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_active_data = null
	_ghost_valid = false
	_drag_start_cell = Vector2i(-1, -1)
	_is_dragging = false
	if was_active:
		placement_cancelled.emit()


func _process(_delta: float) -> void:
	_update_hover()
	if _active_data != null:
		_update_ghost()


func _unhandled_input(event: InputEvent) -> void:
	# Cancel placement.
	if Input.is_action_just_pressed("build_cancel"):
		cancel_placement()
		return

	if _active_data != null:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				if _ghost_valid:
					if _active_data.id == "wall":
						_drag_start_cell = _ghost_cell
						_is_dragging = true
					else:
						_do_place(_active_data, _ghost_cell)
						# Keep placement mode active for non-wall buildings.
				else:
					placement_refused.emit(_refusal(_active_data, _ghost_cell))
			elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				if _is_dragging and _active_data.id == "wall":
					_finish_wall_drag()
					_is_dragging = false
					_drag_start_cell = Vector2i(-1, -1)
			elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				cancel_placement()
	elif event.is_action_pressed("remove_building"):
		# The building pointed at, or else the selected one.
		remove(_hovered_building if _hovered_building != null else selected_building)


## Update ghost mesh position to follow mouse.
func _update_ghost() -> void:
	if camera == null or _ghost == null:
		return
	if _is_over_interface():
		_ghost.visible = false
		_ghost_valid = false
		return
	var mouse_pos := get_viewport().get_mouse_position()
	var ray_origin := camera.project_ray_origin(mouse_pos)
	var ray_dir := camera.project_ray_normal(mouse_pos)

	var t: Variant = ground_plane.intersects_ray(ray_origin, ray_dir)
	if t == null:
		_ghost.visible = false
		return

	_ghost.visible = true
	var hit: Vector3 = t
	_ghost_cell = BuildGrid.world_to_cell(hit)
	var center := BuildGrid.cell_to_world_center(_ghost_cell, _active_data.footprint)
	_ghost.position = center + Vector3(0.0, _active_data.height * 0.5, 0.0)

	# Check validity.
	_ghost_valid = _refusal(_active_data, _ghost_cell) == ""
	_ghost.material_override = _mat_valid if _ghost_valid else _mat_invalid


## Why a building can't be placed at a cell, or "" if it can.
func _refusal(data: BuildingData, cell: Vector2i) -> String:
	var missing := Economy.missing(data.cost)
	if not missing.is_empty():
		return "Not enough %s. A %s costs %s." % [
			" or ".join(missing), data.display_name, Economy.describe(data.cost)
		]
	if not BuildGrid.can_place(cell, data.footprint, data):
		return "Can't build there."
	if data.extracts != "" and Economy.income_at(data, cell).is_empty():
		return "There is no free %s in reach." % Economy.display_name(data.extracts).to_lower()
	return ""


## What the building being placed would bring in where the cursor is.
func get_ghost_income() -> Dictionary:
	if _ghost == null or not _ghost.visible:
		return {}
	return Economy.income_at(_active_data, _ghost_cell)


## Update _hovered_building for the Delete affordance.
func _update_hover() -> void:
	if camera == null:
		return
	if _is_over_interface():
		_hovered_building = null
		return
	_hovered_building = building_at_screen(get_viewport().get_mouse_position())


## True while the cursor is on a panel or button rather than the map.
func _is_over_interface() -> bool:
	return get_viewport().gui_get_hovered_control() != null


## The building drawn at a screen position, or null. This tests the buildings
## themselves, not the ground behind them: seen from low down, the ground under
## the cursor can belong to a different building than the one pointed at.
func building_at_screen(screen_pos: Vector2) -> Node3D:
	var ray_origin := camera.project_ray_origin(screen_pos)
	var ray_dir := camera.project_ray_normal(screen_pos)
	var found: Node3D = null
	var nearest := INF
	for node: Node in buildings_parent.get_children():
		if not node.has_meta("building_data"):
			continue   # the ghost
		var building := node as Node3D
		var hit: Variant = _building_box(building).intersects_ray(ray_origin, ray_dir)
		if hit == null:
			continue
		var distance := ray_origin.distance_squared_to(hit)
		if distance < nearest:
			nearest = distance
			found = building
	return found


## Distance from the camera to a building along the ray through a screen
## position, or INF if the ray misses it.
func distance_to_building(building: Node3D, screen_pos: Vector2) -> float:
	var ray_origin := camera.project_ray_origin(screen_pos)
	var hit: Variant = _building_box(building).intersects_ray(
		ray_origin, camera.project_ray_normal(screen_pos)
	)
	return INF if hit == null else ray_origin.distance_to(hit)


func _building_box(building: Node3D) -> AABB:
	var data: BuildingData = building.get_meta("building_data")
	var size := Vector3(data.footprint.x, data.height, data.footprint.y)
	return AABB(building.global_position - Vector3(size.x * 0.5, 0.0, size.z * 0.5), size)


## Place a single building at the given cell.
func _do_place(data: BuildingData, cell: Vector2i) -> void:
	if _refusal(data, cell) != "" or not Economy.try_spend(data.cost):
		return

	var node := build_node(data, cell)
	buildings_parent.add_child(node)

	_placed_data[node] = data
	_placed_cell[node] = cell

	BuildGrid.place_building(cell, data.footprint, node, data)

	building_placed.emit(node, data, cell)


## Finish dragging a line of walls (single-axis snap).
func _finish_wall_drag() -> void:
	if _drag_start_cell == Vector2i(-1, -1):
		return
	var end_cell := _ghost_cell
	var dx := end_cell.x - _drag_start_cell.x
	var dy := end_cell.y - _drag_start_cell.y

	var cells: Array[Vector2i] = []
	if abs(dx) >= abs(dy):
		# Horizontal line.
		var step: int = 1 if dx >= 0 else -1
		var x := _drag_start_cell.x
		while x != end_cell.x + step:
			cells.append(Vector2i(x, _drag_start_cell.y))
			x += step
	else:
		# Vertical line.
		var step: int = 1 if dy >= 0 else -1
		var y := _drag_start_cell.y
		while y != end_cell.y + step:
			cells.append(Vector2i(_drag_start_cell.x, y))
			y += step

	for cell: Vector2i in cells:
		_do_place(_active_data, cell)


## Remove a placed building — refund full cost, unregister. Does nothing for
## null or for the Town Hall.
func remove(node: Node3D) -> void:
	if node == null or not _placed_data.has(node):
		return
	var data: BuildingData = _placed_data[node]
	if data.unique:
		# Town Hall cannot be removed.
		return
	# Detach from the tree BEFORE the grid change triggers a navmesh rebake,
	# so the bake's geometry parse no longer sees this building's collider.
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	BuildGrid.remove_building(node, data.footprint, data)
	Economy.add(data.cost)
	_placed_data.erase(node)
	_placed_cell.erase(node)
	building_removed.emit(node, data)
	node.queue_free()


## Handle external building destruction (horde kills).
## Removes the node from placer's tracking dictionaries.
func _on_building_destroyed(building_node: Node3D, _data: BuildingData) -> void:
	_placed_data.erase(building_node)
	_placed_cell.erase(building_node)
	if _hovered_building == building_node:
		_hovered_building = null


## Construct a ghost MeshInstance3D (no collision, semi-transparent).
func _make_ghost_mesh(data: BuildingData) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(data.footprint.x, data.height, data.footprint.y)
	mi.mesh = mesh
	mi.material_override = _mat_valid
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if data.attack_damage > 0.0:
		var ring := Selection.make_ring(data.attack_range, 0.05, Selection.RANGE_COLOR)
		ring.position.y -= data.height * 0.5   # the ghost's origin is its middle
		mi.add_child(ring)
	if data.extracts != "":
		var reach := Selection.make_reach_outline(data)
		reach.position.y -= data.height * 0.5
		mi.add_child(reach)
	return mi


## Construct a fully-placed building node: StaticBody3D with collision + mesh.
## Public so main.gd can call it for the auto-placed Town Hall.
func build_node(data: BuildingData, cell: Vector2i) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = data.id + "_" + str(cell.x) + "_" + str(cell.y)

	# Set metadata so Phase 2 can identify buildings.
	body.set_meta("building_id", data.id)
	body.set_meta("building_data", data)

	var center := BuildGrid.cell_to_world_center(cell, data.footprint)
	body.position = center

	# Collision shape.
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(data.footprint.x, data.height, data.footprint.y)
	col.shape = shape
	col.position = Vector3(0.0, data.height * 0.5, 0.0)
	body.add_child(col)

	# Visual mesh.
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(data.footprint.x, data.height, data.footprint.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = data.color
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = Vector3(0.0, data.height * 0.5, 0.0)
	body.add_child(mi)

	return body
