## BuildingPlacer — attached to the main scene.
## Works out what the player is about to build, places it on left-click, and
## removes one on Delete. Walls are placed in lines by dragging. main.gd calls
## cancel_step on right-click and Esc. PlacementPreview draws the plan.
class_name BuildingPlacer
extends Node

## Emitted when the player has placed a building. Workers still have to construct it.
signal building_placed(building_node: Node3D, data: BuildingData, cell: Vector2i)
## Emitted after a click or a line with everything it placed, if anything.
signal plan_placed(building_nodes: Array[Node3D])
## Emitted just before a building is removed, while it is still in place.
signal building_removing(building_node: Node3D)
## Emitted when a building is removed, with what was given back for it.
signal building_removed(building_node: Node3D, data: BuildingData, refund: Dictionary)
## Emitted when all buildings that were to be removed together are gone.
signal removal_finished
## Emitted when active placement is cancelled.
signal placement_cancelled
## Emitted when the player clicks a spot where the building can't go, with a
## sentence saying why.
signal placement_refused(reason: String)
## Emitted when what the next click or release would build has changed.
signal plan_changed

## Height of the slab under a building, and width of the seam between two, in
## world units.
const SLAB_HEIGHT: float = 0.12
const SEAM: float = 0.1
## How far a building's base reaches into the ground.
const BASE_DEPTH: float = 2.0

## Width of the legs of a building that can walk, and the room under its body.
const LEG_WIDTH: float = 0.4
const LEG_ROOM: float = 0.45

## Color of the outline around a building that is not finished.
const SITE_COLOR := Color(0.95, 0.62, 0.20)

# Injected by main.gd.
var camera: Camera3D = null
var buildings_parent: Node3D = null

# Active placement state.
var _active_data: BuildingData = null
# Root cell of the building under the cursor, and whether the cursor is on the map.
var _cell: Vector2i = Vector2i.ZERO
var _is_pointing: bool = false

# Line of walls being dragged.
var _line_start: Vector2i = Vector2i.ZERO
var _drawing_line: bool = false

## What the next click or release will build, in building order. The previews
## show exactly this, and placing builds exactly this. Empty when not placing.
var plan: Array[PlannedBuilding] = []

# Hovered building node for Delete key.
var _hovered_building: Node3D = null
## Set by main.gd. Delete removes these, unless another building is hovered.
var selected_buildings: Array[Node3D] = []

# Map: building_node -> BuildingData it was first placed as, which tells what it cost.
var _placed_data: Dictionary = {}
# Map: building_node -> grid origin cell.
var _placed_cell: Dictionary = {}


func _ready() -> void:
	# Clean up placer state when a building is destroyed by the horde.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.site_removed.connect(_on_site_removed)


## Begin placement mode for a building type.
func start_placement(data: BuildingData) -> void:
	cancel_placement()
	_active_data = data


func is_placing() -> bool:
	return _active_data != null


## The building type being placed, or null.
func get_active_data() -> BuildingData:
	return _active_data


## Cancel active placement without placing anything.
func cancel_placement() -> void:
	var was_active := _active_data != null
	_active_data = null
	_is_pointing = false
	_drawing_line = false
	_update_plan()
	if was_active:
		placement_cancelled.emit()


## True while a line of walls is being dragged out.
func is_drawing_line() -> bool:
	return _drawing_line


func _process(_delta: float) -> void:
	_update_hover()
	if _active_data != null:
		if not _is_over_interface():
			point_at(get_viewport().get_mouse_position())
		elif not _drawing_line:
			_is_pointing = false
		_update_plan()


# The end of a drag is read here, because _unhandled_input never hears of it when
# the button is let go over a panel.
func _input(event: InputEvent) -> void:
	if not _drawing_line or not event is InputEventMouseButton:
		return
	var button := event as InputEventMouseButton
	if button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		finish_line()


func _unhandled_input(event: InputEvent) -> void:
	if _active_data != null:
		if not event is InputEventMouseButton or not event.pressed:
			return
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			press()
	elif event.is_action_pressed("remove_building"):
		# The building pointed at, or else the selected ones.
		if _hovered_building != null and not selected_buildings.has(_hovered_building):
			remove([_hovered_building])
		else:
			remove(selected_buildings)


## Give up the line being dragged, or else stop placing.
func cancel_step() -> void:
	if _drawing_line:
		_drawing_line = false
		_update_plan()
	else:
		cancel_placement()


## Aim at the ground under a screen position.
func point_at(screen_pos: Vector2) -> void:
	var hit: Variant = Terrain.pick(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos)
	)
	if hit == null:
		# Above the horizon. A line keeps the end it had.
		_is_pointing = _drawing_line
		return
	_is_pointing = true
	# Center the footprint on the cursor.
	_cell = BuildGrid.footprint_at(hit, _active_data.footprint).position


## The mouse button went down: place a building, or start a line of walls.
func press() -> void:
	_update_plan()
	if plan.is_empty():
		return
	if _active_data.id == "wall":
		_line_start = _cell
		_drawing_line = true
		_update_plan()
	else:
		_build_plan()


## The mouse button was let go: build the line that was shown.
func finish_line() -> void:
	_build_plan()
	_drawing_line = false
	_update_plan()


func _build_plan() -> void:
	var placed: Array[Node3D] = []
	# Placing changes the plan, so go through a copy.
	for planned: PlannedBuilding in plan.duplicate():
		if planned.status == PlannedBuilding.Status.OK:
			var node := _do_place(planned.data, planned.cell)
			if node != null:
				placed.append(node)
	if not placed.is_empty():
		plan_placed.emit(placed)
	elif not plan.is_empty():
		# Say why. For a line, the first cell with a real problem explains it.
		for planned: PlannedBuilding in plan:
			var reason := _refusal(planned.data, planned.cell)
			if planned.status != PlannedBuilding.Status.ALREADY_BUILT and reason != "":
				placement_refused.emit(reason)
				break
	_update_plan()


# ---------------------------------------------------------------------------
# The plan
# ---------------------------------------------------------------------------

func _update_plan() -> void:
	var new_plan := _make_plan()
	var changed := new_plan.size() != plan.size()
	for i: int in range(new_plan.size()):
		changed = changed or not new_plan[i].same_as(plan[i])
	if changed:
		plan = new_plan
		plan_changed.emit()


func _make_plan() -> Array[PlannedBuilding]:
	var result: Array[PlannedBuilding] = []
	if _active_data == null or not _is_pointing:
		return result
	var cells: Array[Vector2i] = [_cell]
	if _drawing_line:
		cells = line_cells(_line_start, _cell, Input.is_key_pressed(KEY_SHIFT))
	var count := 0
	for cell: Vector2i in cells:
		var status := PlannedBuilding.Status.OK
		var standing := BuildGrid.get_building(cell)
		if standing == null:
			standing = BuildGrid.site_at(cell)
		if _active_data.id == "wall" and standing != null and standing.get_meta("building_id") == "wall":
			status = PlannedBuilding.Status.ALREADY_BUILT
		elif _site_problem(_active_data, cell) != "":
			status = PlannedBuilding.Status.BLOCKED
		elif not Economy.can_afford(Economy.multiply(_active_data.cost, count + 1)):
			status = PlannedBuilding.Status.TOO_EXPENSIVE
		else:
			count += 1
		result.append(PlannedBuilding.new(_active_data, cell, status))
	return result


## Cells of a line of walls. It runs straight along the longer side, or with
## turn_corner goes on around a corner to the end cell.
static func line_cells(from: Vector2i, to: Vector2i, turn_corner: bool) -> Array[Vector2i]:
	var offset := to - from
	var corner := to
	if absi(offset.x) >= absi(offset.y):
		corner.y = from.y
	else:
		corner.x = from.x
	var result: Array[Vector2i] = [from]
	for target: Vector2i in ([corner, to] if turn_corner else [corner]):
		while result.back() != target:
			result.append(result.back() + (target - result.back()).sign())
	return result


## Why a building can't be placed at a cell, or "" if it can.
func _refusal(data: BuildingData, cell: Vector2i) -> String:
	if Progress.problem(data) != "":
		return Progress.problem(data)
	var missing := Economy.missing(data.cost)
	if not missing.is_empty():
		return "Not enough %s. A %s costs %s." % [
			" or ".join(missing), data.display_name, Economy.describe(data.cost)
		]
	return _site_problem(data, cell)


## What is wrong with a spot, leaving the cost aside, or "".
func _site_problem(data: BuildingData, cell: Vector2i) -> String:
	var problem := Terrain.problem(Rect2i(cell, data.footprint))
	if problem != "":
		return problem
	if not BuildGrid.can_place(cell, data.footprint, data):
		return "Can't build there."
	var extract := ExtractAbility.of(data)
	if extract != null and Economy.extracted_at(data, cell).is_empty():
		return "There is no free %s in reach." % Economy.display_name(extract.resource).to_lower()
	return ""


## What the building being placed would collect from deposits where the cursor is.
func get_ghost_extraction() -> Dictionary:
	if plan.is_empty():
		return {}
	return Economy.extracted_at(plan.back().data, plan.back().cell)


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
			continue
		var building := node as Node3D
		var hit: Variant = building_box(building).intersects_ray(ray_origin, ray_dir)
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
	var hit: Variant = building_box(building).intersects_ray(
		ray_origin, camera.project_ray_normal(screen_pos)
	)
	return INF if hit == null else ray_origin.distance_to(hit)


## The space a building takes up as it is drawn.
func building_box(building: Node3D) -> AABB:
	var data: BuildingData = building.get_meta("building_data")
	var size := Vector3(data.footprint.x, data.height, data.footprint.y)
	var corner := building.global_position - Vector3(size.x * 0.5, 0.0, size.z * 0.5)
	return AABB(corner + Vector3(0.0, floor_of(building), 0.0), size)


## The height a building is drawn at. The building itself stays at y = 0.
static func floor_of(building: Node3D) -> float:
	return (building.get_node("Look") as Node3D).position.y


## Put down a single building at the given cell, for workers to construct. Returns it,
## or null if that was not possible.
func _do_place(data: BuildingData, cell: Vector2i) -> Node3D:
	if _refusal(data, cell) != "" or not Economy.try_spend(data.cost):
		return null
	var node := put_site(data, cell)
	building_placed.emit(node, data, cell)
	return node


## Mark the site of a building, without paying for it or checking the spot. If it goes
## up as a later level, first_level is the type it was placed as.
func put_site(data: BuildingData, cell: Vector2i, first_level: BuildingData = null) -> Node3D:
	var node := build_node(data, cell)
	buildings_parent.add_child(node)

	_placed_data[node] = data if first_level == null else first_level
	_placed_cell[node] = cell

	var outline := Selection.make_outline(Vector2(data.footprint) - Vector2.ONE * 0.4, SITE_COLOR)
	outline.name = "SiteOutline"
	node.add_child(outline)
	BuildGrid.add_site(node, cell)
	return node


## What was paid for a placed building, upgrades and improvements included.
func cost_of(node: Node3D) -> Dictionary:
	var first_level: BuildingData = _placed_data[node]
	return Economy.sum(
		first_level.cost_up_to(node.get_meta("building_data")),
		Improvements.price_of(Improvements.levels_of(node))
	)


## Remove placed buildings, finished or not — refund full cost, unregister. Leaves out
## the Town Hall.
func remove(nodes: Array[Node3D]) -> void:
	# The list may be the selection, which changes as buildings go.
	for node: Node3D in nodes.duplicate():
		_remove_one(node)
	removal_finished.emit()


func _remove_one(node: Node3D) -> void:
	if not _placed_data.has(node):
		return
	var data: BuildingData = node.get_meta("building_data")
	if data.unique:
		# Town Hall cannot be removed.
		return
	building_removing.emit(node)
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	if BuildGrid.is_site(node):
		BuildGrid.cancel_site(node)
	else:
		BuildGrid.remove_building(node, data.footprint, data)
	var refund := cost_of(node)
	Economy.add(refund)
	_placed_data.erase(node)
	_placed_cell.erase(node)
	building_removed.emit(node, data, refund)
	node.queue_free()


## Handle external building destruction (horde kills).
## Removes the node from placer's tracking dictionaries.
func _on_building_destroyed(building_node: Node3D, _data: BuildingData) -> void:
	_placed_data.erase(building_node)
	_placed_cell.erase(building_node)
	if _hovered_building == building_node:
		_hovered_building = null


## A site was finished or cancelled.
func _on_site_removed(node: Node3D) -> void:
	node.get_node("SiteOutline").queue_free()
	show_progress(node, 1.0)


## Let a building rise out of the ground as it is constructed, from 0 to 1.
func show_progress(node: Node3D, fraction: float) -> void:
	(node.get_node("Look") as Node3D).scale.y = lerpf(0.1, 1.0, fraction)


## Construct a fully-placed building node.
## Public so main.gd can call it for the auto-placed Town Hall.
func build_node(data: BuildingData, cell: Vector2i) -> Node3D:
	var body := Node3D.new()
	body.name = data.id + "_" + str(cell.x) + "_" + str(cell.y)

	# Set metadata so Phase 2 can identify buildings.
	body.set_meta("building_id", data.id)
	body.set_meta("building_data", data)

	var center := BuildGrid.cell_to_world_center(cell, data.footprint)
	body.position = center

	dress(body, data)
	return body


## Give a building node the look of its type, in place of the one it had.
func dress(body: Node3D, data: BuildingData) -> void:
	var old := body.get_node_or_null("Look")
	if old != null:
		body.remove_child(old)
		old.queue_free()
	var look := Node3D.new()
	look.name = "Look"
	look.position.y = Terrain.plane_height(
		BuildGrid.footprint_at(body.position, data.footprint)
	)
	body.add_child(look)

	# Visuals: a dark slab over the whole footprint, and the building itself a
	# little smaller, so that the slab shows as a seam between neighbors.
	var size := Vector3(data.footprint.x, data.height, data.footprint.y)
	# The slab reaches into the ground, for where the ground beside it is lower.
	var slab := _make_box(
		Vector3(size.x, SLAB_HEIGHT + BASE_DEPTH, size.z), data.color.darkened(0.65)
	)
	slab.position.y -= BASE_DEPTH
	look.add_child(slab)
	if MoveAbility.of(data) == null:
		look.add_child(_make_box(size - Vector3(SEAM, 0.0, SEAM), data.color))
	else:
		_add_legs(look, size, data.color)


## A building that can walk: a body held up by a leg at each corner.
func _add_legs(body: Node3D, size: Vector3, color: Color) -> void:
	var trunk := _make_box(Vector3(size.x - 0.4, size.y - LEG_ROOM, size.z - 0.4), color)
	trunk.position.y += LEG_ROOM
	body.add_child(trunk)
	var out := Vector2(size.x - SEAM - LEG_WIDTH, size.z - SEAM - LEG_WIDTH) * 0.5
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var leg := _make_box(Vector3(LEG_WIDTH, size.y * 0.6, LEG_WIDTH), color.darkened(0.35))
		leg.position.x = side.x * out.x
		leg.position.z = side.y * out.y
		body.add_child(leg)


## A box standing on the ground.
func _make_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = material
	result.position.y = size.y * 0.5
	return result
