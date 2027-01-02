## BuildingPlacer — attached to the main scene.
## Works out what the player is about to build, places it on left-click, and
## removes buildings. A click places one building and is done, or goes on with more of
## them while Shift is held. Dragging before the button is let go turns its front to the cursor. Towers always go on (BuildingData.is_repeated) until the player
## stops, and so do walls, which are drawn as lines and circles.
## main.gd calls cancel_step on right-click and Esc. PlacementPreview draws the plan.
class_name BuildingPlacer
extends Node

## Emitted when the player has placed a building. Workers still have to construct it.
signal building_placed(building_node: Node3D, data: BuildingData, cell: Vector2i)
## Emitted after a click or a line with everything it placed, if anything.
signal plan_placed(building_nodes: Array[Node3D])
## Emitted when a building was put on top of one that can carry it, such as a tower on a wall.
## The node stays the same.
signal building_mounted(building_node: Node3D, below: BuildingData, data: BuildingData)
## Emitted just before a building is removed, while it is still in place.
signal building_removing(building_node: Node3D)
## Emitted when a building is removed, with what was given back for it.
signal building_removed(building_node: Node3D, data: BuildingData, refund: Dictionary)
## Emitted when all buildings that were to be removed together are gone.
signal removal_finished
## Emitted when active placement is cancelled.
signal placement_cancelled
## Emitted when a building has been placed and the player doesn't want more of them.
signal placement_done
## Emitted when the player clicks a spot where the building can't go, with a
## sentence saying why.
signal placement_refused(reason: String)
## Emitted when what the next click or release would build has changed.
signal plan_changed

## The shapes that walls are drawn in.
enum Tool {
	## Drag from one end to the other. Shift turns a corner.
	LINE,
	## From the center to the edge, or the other way around with from_edge.
	CIRCLE,
	## The same with the edge where the wall starts, then go around to where it ends.
	PART_CIRCLE,
}

## How far the player is with a shape or with turning a building.
enum Step {
	NONE,
	## The button is held on a building: it stays there, and its front turns to the cursor.
	TURNING,
	## To the second point, either with the button held or by clicking there.
	STRETCHING,
	GOING_AROUND,
}

const NO_INTELLIGENCE: String = "Not enough Intelligence for another tower. Build a Habitat."

## How far the cursor must be dragged to turn a building, in cells. A click that slips a little
## leaves it as it is.
const TURN_DISTANCE: float = 1.5

## Milliseconds after which the plan is made again even if the cursor rests.
const PLAN_LASTS: int = 200

## Color of the outline around a building that is not finished.
const SITE_COLOR := Color(0.95, 0.62, 0.20)

# Injected by main.gd.
var camera: Camera3D = null
var buildings_parent: Node3D = null
var gathering: Gathering = null
var upgrades: Upgrades = null
var lowering: Lowering = null
var improvements: Improvements = null
var build_area: BuildArea = null

# Active placement state.
var _active_data: BuildingData = null
# Root cell of the building under the cursor, and whether the cursor is on the map.
var _cell: Vector2i = Vector2i.ZERO
var _is_pointing: bool = false
var _spot := Vector3.ZERO   # where on the map the cursor is

## The shape that walls are drawn in; see set_tool.
var tool: Tool = Tool.LINE
## Whether circles begin with a click on the edge and then one on the center, instead of the
## center first. It stays as the player left it.
var from_edge: bool = false
## Which way the front of what is placed looks, see BuildingData.AHEAD. It stays as the player
## left it. An elevator turns by itself; see facing_at.
var facing: int = 0

# While turning: where on the map the button went down, which way the building faced then, and
# whether more of them are wanted after it.
var _held_spot := Vector3.ZERO
var _held_facing: int = 0
var _goes_on: bool = false

# The shape being drawn: the cell where the button went down, and for circles the center in
# cells, the radius, the angle where it starts and how far it goes around from there.
var _step: Step = Step.NONE
var _is_held: bool = false
var _start: Vector2i = Vector2i.ZERO
var _center: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _start_angle: float = 0.0
var _turn: float = 0.0

## What the next click or release will build, in building order. The previews
## show exactly this, and placing builds exactly this. Empty when not placing.
var plan: Array[PlannedBuilding] = []
## Cells that only help with drawing a circle: its center, and all of it for a part.
var guide: Array[Vector2i] = []

## Everything about the pointer and the shape that the plan was made for, and when, in milliseconds.
## See _keep_plan_fresh.
var _planned_for: Array = []
var _planned_at: int = 0

# Map: building_node -> BuildingData it was first placed as, which tells what it cost.
var _placed_data: Dictionary = {}
# Map: building_node -> grid origin cell.
var _placed_cell: Dictionary = {}


func _ready() -> void:
	# Clean up placer state when a building is destroyed by the horde.
	BuildGrid.building_destroyed.connect(_on_building_destroyed)
	BuildGrid.site_removed.connect(_on_site_removed)
	# However a tower comes or goes.
	BuildGrid.building_registered.connect(count_intelligence.unbind(3))
	BuildGrid.building_unregistered.connect(count_intelligence.unbind(2))
	BuildGrid.building_upgraded.connect(count_intelligence.unbind(3))
	BuildGrid.site_added.connect(count_intelligence.unbind(3))
	BuildGrid.site_removed.connect(count_intelligence.unbind(1))
	BuildGrid.site_changed.connect(count_intelligence.unbind(2))


## Begin placement mode for a building type.
func start_placement(data: BuildingData) -> void:
	cancel_placement()
	_active_data = data
	tool = Tool.LINE


## Draw walls in another shape from now on. Gives up the one being drawn.
func set_tool(new_tool: Tool) -> void:
	tool = new_tool
	_step = Step.NONE
	_update_plan()


## Turn what is being placed by quarters, clockwise as seen from above. Returns false if it
## can't be turned.
func turn(quarters: int) -> bool:
	if _active_data == null or not _active_data.can_turn():
		return false
	facing = posmod(facing + quarters, 4)
	_held_facing = facing
	if _is_pointing:
		aim_at(_spot)
	_update_plan()
	return true


## Which way a building would face if it were placed at a cell now.
func facing_at(data: BuildingData, cell: Vector2i) -> int:
	if data.can_turn():
		return facing
	var elevator := ElevatorAbility.of(data)
	var lift := null if elevator == null else Elevators.lift_at(cell, data.footprint, elevator)
	return 0 if lift == null else BuildingData.facing_towards(lift.platform - lift.head)


func is_placing() -> bool:
	return _active_data != null


## The building type being placed, or null.
func get_active_data() -> BuildingData:
	return _active_data


## What the next click would cost: all of a line or circle, also what there isn't enough for.
func plan_cost() -> Dictionary:
	if _active_data == null:
		return {}
	var count := 0
	for planned: PlannedBuilding in plan:
		if planned.status in [PlannedBuilding.Status.OK, PlannedBuilding.Status.TOO_EXPENSIVE]:
			count += 1
	return Economy.multiply(_active_data.cost, maxi(count, 1))


## Cancel active placement without placing anything.
func cancel_placement() -> void:
	var was_active := _active_data != null
	_active_data = null
	_is_pointing = false
	_step = Step.NONE
	_update_plan()
	if was_active:
		placement_cancelled.emit()


## Begin circles at the edge or at the center from now on. Gives up the one being drawn.
func set_from_edge(value: bool) -> void:
	from_edge = value
	_step = Step.NONE
	_update_plan()


## True while a line or circle of walls is being drawn.
func is_drawing() -> bool:
	return has_begun() and _step != Step.TURNING


## True between the first click and the end of a shape, and while the button is held on a building.
func has_begun() -> bool:
	return _step != Step.NONE


## The radius of the circle being drawn in cells, or 0.
func drawn_radius() -> int:
	return roundi(_radius) if is_drawing() and tool != Tool.LINE else 0


## The angle of the line being drawn as it lies on the map, in degrees, from 0 to 175. 0 is
## along x, and it grows counterclockwise. -1 if there is no line or it turns a corner.
func drawn_angle() -> int:
	if not is_drawing() or tool != Tool.LINE or _cell == _start or _is_turning_corner():
		return -1
	return posmod(-WallShapes.snapped_angle(_start, _cell), 180)


func _is_turning_corner() -> bool:
	return Input.is_key_pressed(KEY_SHIFT)


func _process(_delta: float) -> void:
	if _active_data != null:
		if not _is_over_interface():
			point_at(get_viewport().get_mouse_position())
		elif not has_begun():
			_is_pointing = false
		_keep_plan_fresh()


# The end of a drag is read here, because _unhandled_input never hears of it when
# the button is let go over a panel.
func _input(event: InputEvent) -> void:
	if not _is_held or not event is InputEventMouseButton:
		return
	var button := event as InputEventMouseButton
	if button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		release(button.shift_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if _active_data == null or not event is InputEventMouseButton or not event.pressed:
		return
	var button := event as InputEventMouseButton
	if button.button_index == MOUSE_BUTTON_LEFT:
		press(button.shift_pressed)


## Give up the shape being drawn or the building being turned, or else stop placing.
func cancel_step() -> void:
	if has_begun():
		if _step == Step.TURNING:
			facing = _held_facing
		_step = Step.NONE
		_update_plan()
	else:
		cancel_placement()


## Aim at the ground under a screen position.
func point_at(screen_pos: Vector2) -> void:
	screen_pos = TubeGlass.to_picture(screen_pos)
	var hit: Variant = Terrain.pick(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos)
	)
	if hit == null:
		# Above the horizon. A shape keeps the end it had, and a building its front.
		_is_pointing = has_begun()
		return
	aim_at(hit)


## Aim at a spot on the map.
func aim_at(spot: Vector3) -> void:
	_is_pointing = true
	_spot = spot
	if _step == Step.TURNING:
		var way := spot - _held_spot
		way.y = 0.0
		var is_dragged := way.length() >= TURN_DISTANCE * BuildGrid.CELL_SIZE
		facing = BuildingData.facing_towards(way) if is_dragged else _held_facing
		spot = _held_spot
	# Center the footprint on the cursor.
	_cell = BuildGrid.footprint_at(
		spot, _active_data.turned(facing if _active_data.can_turn() else 0)).position
	if not is_drawing() or tool == Tool.LINE:
		return
	if _step == Step.STRETCHING and from_edge:
		# Exactly through the cell that was clicked, whatever the center.
		_center = _center_at(_cell)
		_radius = (Vector2(_start) - _center).length()
		_start_angle = (Vector2(_start) - _center).angle()
		_turn = 0.0
		return
	var arm := Vector2(spot.x, spot.z) / BuildGrid.CELL_SIZE - Vector2.ONE * 0.5 - _center
	if _step == Step.STRETCHING:
		_radius = roundf(arm.length())
		_start_angle = arm.angle()
		_turn = 0.0
	elif arm.length() > 0.5:   # so close to the center, the angle jumps around
		_turn += angle_difference(_start_angle + _turn, arm.angle())


## The mouse button went down: hold a building to turn it, or start or end a shape. What can't
## be turned is placed at once. With go_on, more of the same building can be placed after it.
func press(go_on: bool = false) -> void:
	_update_plan()
	if plan.is_empty():
		return
	if _step == Step.GOING_AROUND:
		_finish_shape()
	elif _step == Step.STRETCHING:
		_end_stretching()
	elif _active_data.is_drawn:
		_start = _cell
		_center = _center_at(_cell)
		_radius = 0.0
		_step = Step.STRETCHING
		_is_held = true
		_update_plan()
	elif _active_data.can_turn():
		_held_spot = _spot
		_held_facing = facing
		_goes_on = go_on
		_step = Step.TURNING
		_is_held = true
	else:
		_place_one(go_on)


func _place_one(go_on: bool) -> void:
	if _build_plan() and not go_on and not _active_data.is_repeated:
		_active_data = null
		_is_pointing = false
		_update_plan()
		placement_done.emit()


## The mouse button was let go: place the building that was held. For a shape, after a drag that
## is the second point. After a click, that still has to be clicked, except for lines, which are
## a single wall then. More of the same building can follow if Shift is held now or was before.
func release(go_on: bool = false) -> void:
	_is_held = false
	if _step == Step.TURNING:
		_update_plan()
		_step = Step.NONE
		_place_one(go_on or _goes_on)
	elif _step == Step.STRETCHING:
		_end_stretching()


func _end_stretching() -> void:
	if tool != Tool.LINE and _radius == 0.0:
		return   # no second point yet
	if tool == Tool.PART_CIRCLE:
		_step = Step.GOING_AROUND
	else:
		_finish_shape()


func _finish_shape() -> void:
	_build_plan()
	_step = Step.NONE
	_update_plan()


## The center of a circle that starts at a cell, in cells. On a building it is the middle of
## that, so that the circle goes around it evenly.
func _center_at(cell: Vector2i) -> Vector2:
	var building := BuildGrid.get_building(cell)
	if building == null:
		building = BuildGrid.site_at(cell)
	if building == null:
		return cell
	return Vector2(building.position.x, building.position.z) / BuildGrid.CELL_SIZE - Vector2.ONE * 0.5


## Returns true if anything was placed.
func _build_plan() -> bool:
	var placed: Array[Node3D] = []
	var mounted := false
	# Placing changes the plan, so go through a copy.
	for planned: PlannedBuilding in plan.duplicate():
		if planned.status == PlannedBuilding.Status.OK:
			var below := carrier_at(planned.data, planned.cell)
			if below != null:
				mounted = mount(below, planned.data, planned.facing) == "" or mounted
				continue
			var node := _do_place(planned.data, planned.cell, planned.facing)
			if node != null:
				placed.append(node)
	if not placed.is_empty():
		plan_placed.emit(placed)
	elif not mounted and not plan.is_empty():
		# Say why. For a shape, the first cell with a real problem explains it.
		for planned: PlannedBuilding in plan:
			var reason := _refusal(planned.data, planned.cell, planned.facing)
			if planned.status != PlannedBuilding.Status.ALREADY_BUILT and reason != "":
				placement_refused.emit(reason)
				break
	_update_plan()
	return mounted or not placed.is_empty()


# ---------------------------------------------------------------------------
# The plan
# ---------------------------------------------------------------------------

## Make the plan again if something else is pointed at. If not, only every now and then, because
## what stands around, or how much money there is, may have changed. A click always makes it anew.
func _keep_plan_fresh() -> void:
	var made_for := [
		_active_data, _is_pointing, _cell, facing, tool, _step, _start, _center, _radius, _start_angle,
		_turn, is_drawing() and _is_turning_corner(),
	]
	if made_for != _planned_for or Time.get_ticks_msec() - _planned_at >= PLAN_LASTS:
		_planned_for = made_for
		_update_plan()


func _update_plan() -> void:
	_planned_at = Time.get_ticks_msec()
	var new_plan := _make_plan()
	var new_guide := _make_guide()
	var changed := new_plan.size() != plan.size() or new_guide != guide
	for i: int in range(new_plan.size()):
		changed = changed or not new_plan[i].same_as(plan[i])
	if changed:
		plan = new_plan
		guide = new_guide
		plan_changed.emit()


func _make_plan() -> Array[PlannedBuilding]:
	var result: Array[PlannedBuilding] = []
	if _active_data == null or not _is_pointing:
		return result
	var count := 0
	for cell: Vector2i in _cells_to_build():
		var status := PlannedBuilding.Status.OK
		var faces := facing_at(_active_data, cell)
		var standing := BuildGrid.get_building(cell)
		if standing == null:
			standing = BuildGrid.site_at(cell)
		if _active_data.is_drawn and standing != null and _is_part_of_wall(standing):
			status = PlannedBuilding.Status.ALREADY_BUILT
		elif _site_problem(_active_data, cell, faces) != "":
			status = PlannedBuilding.Status.BLOCKED
		elif (
			not Economy.can_afford(Economy.multiply(_active_data.cost, count + 1))
			or not Economy.can_think_for(_active_data.intelligence * (count + 1))
		):
			status = PlannedBuilding.Status.TOO_EXPENSIVE
		else:
			count += 1
		result.append(PlannedBuilding.new(_active_data, cell, status, faces))
	return result


## The root cells of what is being placed. The last one is where the cursor is, or for a
## circle from the edge, where that began.
func _cells_to_build() -> Array[Vector2i]:
	if not is_drawing():
		return [_cell]
	var cells: Array[Vector2i] = [_start]
	if tool == Tool.LINE:
		if _is_turning_corner():
			cells = WallShapes.corner(_start, _cell)
		else:
			cells = WallShapes.line(_start, _cell)
	elif _radius > 0:
		var turn := _turn if tool == Tool.PART_CIRCLE else -TAU
		cells = WallShapes.part_of_circle(_center, _radius, _start_angle, turn)
		if tool == Tool.CIRCLE:
			# It starts at the cursor. End there instead.
			cells.reverse()
	return cells.filter(BuildGrid.contains)


func _make_guide() -> Array[Vector2i]:
	if not is_drawing() or tool == Tool.LINE or _radius == 0.0:
		return []
	var cells: Array[Vector2i] = [Vector2i(_center.floor())]
	if tool == Tool.PART_CIRCLE:
		cells.append_array(WallShapes.circle(_center, _radius))
	return cells.filter(BuildGrid.contains)


## True for what the wall being placed can pass over: walls, and what they carry.
func _is_part_of_wall(building: Node3D) -> bool:
	var data: BuildingData = building.get_meta("building_data")
	return data == _active_data or data in _active_data.can_carry


## Why a building can't be placed at a cell, or "" if it can.
func _refusal(data: BuildingData, cell: Vector2i, faces: int) -> String:
	if Progress.problem(data) != "":
		return Progress.problem(data)
	var missing := Economy.missing(data.cost)
	if not missing.is_empty():
		return "Not enough %s. A %s costs %s." % [
			" or ".join(missing), data.display_name, Economy.describe(data.cost)
		]
	if not Economy.can_think_for(data.intelligence):
		return NO_INTELLIGENCE
	return _site_problem(data, cell, faces)


## What is wrong with a spot, leaving the cost aside, or "".
func _site_problem(data: BuildingData, cell: Vector2i, faces: int) -> String:
	var area := Rect2i(cell, data.turned(faces))
	var problem := Terrain.problem(area)
	if problem != "":
		return problem
	if not build_area.covers(area):
		return "That is outside your building area. A Pilgrim's Waystation extends it."
	if carrier_at(data, cell) != null:
		return ""
	var below := BuildGrid.get_building(cell)
	if below != null and _is_lowered(below):
		return "Raise the %s first." % (below.get_meta("building_data") as BuildingData).display_name
	if not BuildGrid.can_place(cell, area.size, data):
		return "Can't build there."
	var extract := ExtractAbility.of(data)
	if extract != null and gathering.first_patch(data, area) == null:
		return "No free %s can be reached from there." % Economy.display_name(extract.resource).to_lower()
	var elevator := ElevatorAbility.of(data)
	if elevator != null and Elevators.lift_at(cell, data.footprint, elevator) == null:
		return "An elevator must stand right at the foot of a cliff, with open ground on top."
	return ""


## What the gatherer that comes with the building being placed would bring in a minute, if it
## were placed where the cursor is.
func get_ghost_extraction() -> Dictionary:
	if plan.is_empty():
		return {}
	return gathering.expected_at(plan.back().data, plan.back().footprint())


## True while the cursor is on a panel or button rather than the map.
func _is_over_interface() -> bool:
	return get_viewport().gui_get_hovered_control() != null


## The building drawn at a screen position, or null. This tests the buildings
## themselves, not the ground behind them: seen from low down, the ground under
## the cursor can belong to a different building than the one pointed at.
func building_at_screen(screen_pos: Vector2) -> Node3D:
	screen_pos = TubeGlass.to_picture(screen_pos)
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
	screen_pos = TubeGlass.to_picture(screen_pos)
	var ray_origin := camera.project_ray_origin(screen_pos)
	var hit: Variant = building_box(building).intersects_ray(
		ray_origin, camera.project_ray_normal(screen_pos)
	)
	return INF if hit == null else ray_origin.distance_to(hit)


## The space a building takes up as it is drawn.
func building_box(building: Node3D) -> AABB:
	var data: BuildingData = building.get_meta("building_data")
	var cells := BuildGrid.size_of(building)
	var size := Vector3(
		cells.x, BuildingLook.LOWERED_HEIGHT if BuildGrid.is_lowered(building) else data.height,
		cells.y)
	var corner := building.global_position - Vector3(size.x * 0.5, 0.0, size.z * 0.5)
	return AABB(corner + Vector3(0.0, floor_of(building), 0.0), size)


## The height a building is drawn at. The building itself stays at y = 0.
static func floor_of(building: Node3D) -> float:
	return (building.get_node("Look") as Node3D).position.y


## Put down a single building at the given cell, for workers to construct. Returns it,
## or null if that was not possible.
func _do_place(data: BuildingData, cell: Vector2i, faces: int) -> Node3D:
	if _refusal(data, cell, faces) != "" or not Economy.try_spend(data.cost):
		return null
	var node := put_site(data, cell, faces)
	building_placed.emit(node, data, cell)
	return node


## Mark the site of a building, without paying for it or checking the spot. If it goes
## up as a later level, first_level is the type it was placed as.
func put_site(
		data: BuildingData, cell: Vector2i, faces: int, first_level: BuildingData = null) -> Node3D:
	var node := build_node(data, cell, faces)
	buildings_parent.add_child(node)

	_placed_data[node] = data if first_level == null else first_level
	_placed_cell[node] = cell

	var outline := Selection.make_outline(Vector2(data.turned(faces)) - Vector2.ONE * 0.4, SITE_COLOR)
	outline.name = "SiteOutline"
	node.add_child(outline)
	BuildGrid.add_site(node, cell)
	return node


## The building or site at a cell that a type can be put on top of, or null.
func carrier_at(data: BuildingData, cell: Vector2i) -> Node3D:
	var below := BuildGrid.get_building(cell)
	if below == null:
		below = BuildGrid.site_at(cell)
	if below == null or upgrades.is_upgrading(below) or _is_lowered(below):
		return null
	return below if data in (below.get_meta("building_data") as BuildingData).can_carry else null


## True for one that is in the ground, or goes there.
func _is_lowered(building: Node3D) -> bool:
	return BuildGrid.is_lowered(building) or lowering.is_sinking(building)


## Pay for a building and put it on top of one that can carry it. One that stands goes on
## closing the way until it is done, and a site just becomes the other building. Returns why
## that is not possible, or "".
func mount(below: Node3D, data: BuildingData, faces: int = 0) -> String:
	var old: BuildingData = below.get_meta("building_data")
	if BuildGrid.is_site(below):
		if Progress.problem(data) != "":
			return Progress.problem(data)
		if not Economy.can_think_for(data.intelligence - old.intelligence):
			return NO_INTELLIGENCE
		if not Economy.try_spend(data.cost):
			return "Not enough %s." % " or ".join(Economy.missing(data.cost))
		below.set_meta("facing", faces)
		_change_site(below, data)
	else:
		var refusal := upgrades.order(below, data)
		if refusal != "":
			return refusal
		# A wall looks the same from everywhere, so nobody sees it turn.
		below.set_meta("facing", faces)
	building_mounted.emit(below, old, data)
	return ""


## Take a building off what carries it, finished or not. Returns what was given back, which is
## all it cost, or an empty dictionary if it isn't there.
func unmount(node: Node3D, below: BuildingData, data: BuildingData) -> Dictionary:
	if upgrades.next_of(node) == data:
		return upgrades.cancel(node)
	if node.get_meta("building_data") != data:
		return {}
	var refund := improvements.cancel_all(node)
	var paid := Economy.sum(data.cost, Improvements.price_of(Improvements.levels_of(node)))
	Economy.gain_from(node, paid)
	Improvements.clear(node)
	if BuildGrid.is_site(node):
		_change_site(node, below)
	else:
		BuildGrid.upgrade_building(node, below)
		dress(node, below)
	return Economy.sum(refund, paid)


## Tell Economy how much of the intelligence all towers take up, sites and those on order included.
func count_intelligence() -> void:
	var total := upgrades.intelligence_to_come() if upgrades != null else 0
	for building: Node3D in BuildGrid.buildings_by_age() + BuildGrid.sites().keys():
		total += (building.get_meta("building_data") as BuildingData).intelligence
	Economy.set_intelligence_used(total)


func _change_site(node: Node3D, data: BuildingData) -> void:
	# The look first, because whoever hears of the change may show something on it.
	node.set_meta("building_data", data)
	dress(node, data)
	BuildGrid.change_site(node, data)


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
		BuildGrid.remove_building(node, BuildGrid.size_of(node), data)
	var refund := cost_of(node)
	Economy.gain_from(node, refund)
	_placed_data.erase(node)
	_placed_cell.erase(node)
	building_removed.emit(node, data, refund)
	node.queue_free()


## Handle external building destruction (horde kills).
## Removes the node from placer's tracking dictionaries.
func _on_building_destroyed(building_node: Node3D, _data: BuildingData) -> void:
	_placed_data.erase(building_node)
	_placed_cell.erase(building_node)


## A site was finished or cancelled.
func _on_site_removed(node: Node3D) -> void:
	node.get_node("SiteOutline").queue_free()
	show_progress(node, 1.0)


## Show how far a building has been constructed, from 0 to 1.
func show_progress(node: Node3D, fraction: float) -> void:
	BuildingLook.of(node).show_progress(fraction)


## Construct a fully-placed building node.
## Public so main.gd can call it for the auto-placed Town Hall.
func build_node(data: BuildingData, cell: Vector2i, faces: int = 0) -> Node3D:
	var body := Node3D.new()
	body.name = data.id + "_" + str(cell.x) + "_" + str(cell.y)

	body.set_meta("building_data", data)
	body.set_meta("facing", faces)

	var center := BuildGrid.cell_to_world_center(cell, data.turned(faces))
	body.position = center

	dress(body, data)
	return body


## Give a building node the look of its type, in place of the one it had.
func dress(body: Node3D, data: BuildingData) -> void:
	var old := body.get_node_or_null("Look")
	if old != null:
		body.remove_child(old)
		old.queue_free()
	var look := BuildingLook.create(data, BuildGrid.facing_of(body))
	if old != null:
		look.go_on_from(old)
	look.position.y = Terrain.plane_height(
		BuildGrid.footprint_at(body.position, BuildGrid.size_of(body))
	)
	body.add_child(look)
	look.show_levels(Improvements.levels_of(body))


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Give every building and site a number.
func number_buildings(links: SaveLinks) -> void:
	for building: Node3D in _all_buildings():
		links.add(building)


## Those that walk first, because where they are others may stand by now, and then the rest from
## the oldest to the newest, because the oldest of a type can earn the most.
func _all_buildings() -> Array[Node3D]:
	var result: Array[Node3D] = []
	result.assign(BuildGrid.walking_buildings())
	for building: Node3D in BuildGrid.buildings_by_age():
		if not BuildGrid.is_walking(building):
			result.append(building)
	result.append_array(BuildGrid.sites().keys())
	return result


func save(links: SaveLinks) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for building: Node3D in _all_buildings():
		var data: BuildingData = building.get_meta("building_data")
		var is_walking := BuildGrid.is_walking(building)
		result.append({
			"link": links.number_of(building),
			"type": SaveLinks.path_of(data),
			# What it was placed as. The Town Hall wasn't placed by anybody.
			"first_type": SaveLinks.path_of(_placed_data.get(building)),
			"placed_at": _placed_cell.get(building, Vector2i.ZERO),
			"cell": (
				BuildGrid.footprint_at(building.position, BuildGrid.size_of(building)).position if is_walking
				else BuildGrid.footprint_of(building).position),
			"position": building.position,
			"facing": BuildGrid.facing_of(building),
			"is_site": BuildGrid.is_site(building),
			"is_walking": is_walking,
			"is_lowered": BuildGrid.is_lowered(building),
			"health": BuildGrid.get_health(building),
			"full_health": BuildGrid.full_health_of(building),
			"levels": Improvements.save_levels(building),
			"kills": KillCount.of_building(building).kills,
		})
	return result


## Put up everything that was there. Call restore_health last of all, because what makes
## buildings stronger comes in between.
func restore(saved: Array, links: SaveLinks) -> void:
	var lowered: Array[Node3D] = []
	for row: Dictionary in saved:
		var data := SaveLinks.data_at(row["type"]) as BuildingData
		var first := SaveLinks.data_at(row["first_type"]) as BuildingData
		var cell: Vector2i = row["cell"]
		var faces: int = row.get("facing", 0)
		var building: Node3D = null
		if row["is_site"]:
			building = put_site(data, cell, faces, first)
		else:
			building = build_node(data, cell, faces)
			buildings_parent.add_child(building)
			if first != null:
				_placed_data[building] = first
			BuildGrid.place_building(cell, data.turned(faces), building, data)
			if row["is_walking"]:
				BuildGrid.lift_building(building)
				building.position = row["position"]
			if row.get("is_lowered", false):
				lowered.append(building)
				BuildingLook.of(building).show_lowered(1.0)
		if first != null:
			_placed_cell[building] = row["placed_at"]
		Improvements.restore_levels(building, row["levels"])
		KillCount.of_building(building).kills = row.get("kills", 0)
		BuildingLook.of(building).show_levels(Improvements.levels_of(building))
		links.set_number(building, row["link"])
	if not lowered.is_empty():
		BuildGrid.set_lowered(lowered, true)


static func restore_health(saved: Array, links: SaveLinks) -> void:
	for row: Dictionary in saved:
		if not row["is_site"]:
			var building := links.building(row["link"])
			var data: BuildingData = building.get_meta("building_data")
			BuildGrid.restore_health(
				building, row["health"] * BuildGrid.full_health_of(building) / row["full_health"])
