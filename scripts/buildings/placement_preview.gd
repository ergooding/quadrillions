## PlacementPreview — shows what the next click or drag will build: every cell it
## takes up, which parts won't work, what it costs, and for walls and towers how far it is
## from other walls and towers.
class_name PlacementPreview
extends Node3D

const OK_COLOR := Color(0.35, 1.0, 0.40)
const EXISTING_COLOR := Color(0.75, 0.80, 0.85)
const BLOCKED_COLOR := Color(1.0, 0.22, 0.18)
const EXPENSIVE_COLOR := Color(1.0, 0.70, 0.15)
const GUIDE_COLOR := Color(0.45, 0.85, 1.0)
const GHOST_ALPHA: float = 0.40

## Farthest wall or tower that gets a distance shown, in cells.
const GUIDE_REACH: int = 10
const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null

var _ghosts: MultiMesh = null
var _ghost_mesh: BoxMesh = null
var _tiles: MultiMesh = null
var _extras: Node3D = null   # range and reach outlines
var _range: RangeOutline = null   # the part of _extras for shots
var _extras_data: BuildingData = null
## What a single building will look like, and the arrow at its front. Walls have neither.
var _model: BuildingLook = null
var _front: FrontMark = null
var _front_label: MapLabel = null
var _model_of: Array = []   # what _model was made for: the type and which way it faces
var _summary: MapLabel = null
var _guide_labels: Array[MapLabel] = []


func _ready() -> void:
	_ghost_mesh = BoxMesh.new()
	var ghost_material := StandardMaterial3D.new()
	ghost_material.vertex_color_use_as_albedo = true
	ghost_material.vertex_color_is_srgb = true
	ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghosts = _add_multimesh(_ghost_mesh, ghost_material)

	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE * 0.96
	var tile_material := ShaderMaterial.new()
	tile_material.shader = preload("res://scripts/buildings/plan_tile.gdshader")
	tile_material.render_priority = 1
	Terrain.drape(tile_material)
	_tiles = _add_multimesh(tile, tile_material)

	_summary = MapLabel.create(camera, UiArt.TEXT)
	_summary.keep_on_screen = true
	add_child(_summary)
	_front_label = MapLabel.create(camera, FrontMark.COLOR)
	add_child(_front_label)
	for direction: Vector2i in DIRECTIONS:
		var label := MapLabel.create(camera, GUIDE_COLOR)
		add_child(label)
		_guide_labels.append(label)

	placer.plan_changed.connect(_refresh)
	_refresh()


func _add_multimesh(mesh: Mesh, material: Material) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	node.extra_cull_margin = 20.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return multimesh


static func status_color(status: PlannedBuilding.Status) -> Color:
	match status:
		PlannedBuilding.Status.OK:
			return OK_COLOR
		PlannedBuilding.Status.ALREADY_BUILT:
			return EXISTING_COLOR
		PlannedBuilding.Status.TOO_EXPENSIVE:
			return EXPENSIVE_COLOR
	return BLOCKED_COLOR


func _refresh() -> void:
	var plan := placer.plan
	var footprints: Array[Rect2i] = []
	for planned: PlannedBuilding in plan:
		if planned.status == PlannedBuilding.Status.OK:
			footprints.append(planned.footprint())
	Terrain.show_planned(footprints)
	_refresh_extras(plan)
	_refresh_model(plan)
	_refresh_ghosts(plan)
	var marks: Array = []   # [cell, color]
	for cell: Vector2i in placer.guide:
		if not _is_planned(cell, plan):
			marks.append([cell, Color(GUIDE_COLOR, 0.45)])
	for planned: PlannedBuilding in plan:
		_mark_footprint(planned, marks)
		_mark_lift(planned, marks)
	_refresh_guides(plan, marks)
	_tiles.instance_count = marks.size()
	for i: int in range(marks.size()):
		var at := BuildGrid.cell_to_world_center(marks[i][0], Vector2i.ONE)
		_tiles.set_instance_transform(i, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.03, 0.0)))
		_tiles.set_instance_color(i, marks[i][1])
	_refresh_summary(plan)


## Show the building itself and where its front is.
func _refresh_model(plan: Array[PlannedBuilding]) -> void:
	var last: PlannedBuilding = null if plan.is_empty() else plan.back()
	if last != null and not last.data.has_front():
		last = null
	var wanted := [] if last == null else [last.data, last.facing]
	if wanted != _model_of:
		_model_of = wanted
		if _model != null:
			_model.queue_free()
			_front.queue_free()
			_model = null
			_front = null
		if last != null:
			_model = BuildingLook.create(last.data, last.facing)
			_model.process_mode = Node.PROCESS_MODE_DISABLED
			add_child(_model)
			_front = FrontMark.new(last.data, last.facing)
			add_child(_front)
	_front_label.shown_text = ""
	if last == null:
		return
	_model.position = _floor_center(last)
	_front.position = last.center()
	# Next to a tower, the word would hide the distances.
	if not _is_defense(last.data):
		_front_label.show_at(
			Terrain.lift(last.center() + FrontMark.label_spot(last.data, last.facing)), "Front")


## Where one would get on and off an elevator.
func _mark_lift(planned: PlannedBuilding, marks: Array) -> void:
	var elevator := ElevatorAbility.of(planned.data)
	if elevator == null:
		return
	var lift := Elevators.lift_at(planned.cell, planned.data.footprint, elevator)
	if lift == null:
		return
	for end: Vector3 in [lift.foot, lift.head]:
		for cell: Vector2i in StandPlanner.cells_of(BuildGrid.footprint_at(end, Vector2i(2, 2))):
			if BuildGrid.is_free(cell) and not planned.footprint().has_point(cell) and (
				BuildGrid.cell_to_world_center(cell, Vector2i.ONE).distance_to(end) < 0.6
			):
				marks.append([cell, Color(GUIDE_COLOR, 0.8)])


func _refresh_ghosts(plan: Array[PlannedBuilding]) -> void:
	# A building that already stands there needs no ghost, and neither does one that shows its
	# model, unless something is wrong. The cells below it tell that all is well.
	var ghosts := plan.filter(func(planned: PlannedBuilding) -> bool:
		return planned.status != PlannedBuilding.Status.ALREADY_BUILT and (
			_model == null or planned.status != PlannedBuilding.Status.OK))
	_ghosts.instance_count = ghosts.size()
	for i: int in range(ghosts.size()):
		var planned: PlannedBuilding = ghosts[i]
		# Slightly bigger than the real thing, so the two don't flicker where
		# they overlap.
		var cells := planned.footprint().size
		_ghost_mesh.size = Vector3(cells.x, planned.data.height + 0.02, cells.y)
		_ghosts.set_instance_transform(i, Transform3D(
			Basis.IDENTITY, _floor_center(planned) + Vector3(0.0, planned.data.height * 0.5, 0.0)
		))
		_ghosts.set_instance_color(i, Color(status_color(planned.status), GHOST_ALPHA))


## The middle of a planned building's plane. Where it can't stand, the ground's height.
func _floor_center(planned: PlannedBuilding) -> Vector3:
	if Terrain.problem(planned.footprint()) != "":
		return Terrain.lift(planned.center())
	return planned.center() + Vector3(0.0, Terrain.plane_height(planned.footprint()), 0.0)


## Mark each cell of a footprint. If only some cells are in the way, only those
## turn red.
func _mark_footprint(planned: PlannedBuilding, marks: Array) -> void:
	var cells: Array[Vector2i] = []
	var any_in_the_way := false
	for x: int in range(planned.footprint().size.x):
		for y: int in range(planned.footprint().size.y):
			var cell := planned.cell + Vector2i(x, y)
			cells.append(cell)
			any_in_the_way = any_in_the_way or _is_in_the_way(cell)
	for cell: Vector2i in cells:
		var color := status_color(planned.status)
		if (
			planned.status == PlannedBuilding.Status.BLOCKED
			and any_in_the_way and not _is_in_the_way(cell)
		):
			color = OK_COLOR
		marks.append([cell, color])


## True if a cell is what keeps a building from going there.
func _is_in_the_way(cell: Vector2i) -> bool:
	return not BuildGrid.is_free(cell) or not placer.build_area.has_cell(cell)


## Count the free cells between the wall or tower under the cursor and the next ones in each
## direction. Other buildings get no distances, and none are shown to them.
func _refresh_guides(plan: Array[PlannedBuilding], marks: Array) -> void:
	for label: MapLabel in _guide_labels:
		label.shown_text = ""
	if plan.is_empty() or not _is_defense(plan.back().data):
		return
	var last: PlannedBuilding = plan.back()
	var footprint := last.footprint()
	for i: int in range(DIRECTIONS.size()):
		var gap := _gap_cells(footprint, DIRECTIONS[i], plan)
		if gap.is_empty():
			continue
		for cell: Vector2i in gap:
			marks.append([cell, Color(GUIDE_COLOR, 0.45)])
		var middle := (Vector2(gap.front()) + Vector2(gap.back())) * 0.5 + Vector2.ONE * 0.5
		_guide_labels[i].show_at(Terrain.lift(Vector3(middle.x, 0.0, middle.y)), str(gap.size()))


## Walls and towers.
func _is_defense(data: BuildingData) -> bool:
	return data.category == BuildingData.Category.DEFENSIVE


func _has_defense(cell: Vector2i) -> bool:
	var building := BuildGrid.get_building(cell)
	if building == null:
		building = BuildGrid.site_at(cell)
	return building != null and _is_defense(building.get_meta("building_data"))


## The free cells from a footprint to the nearest wall or tower straight ahead, or none if
## there is none in reach, something else is in between, or the two already touch. Sites count
## as if they stood.
func _gap_cells(
		footprint: Rect2i, direction: Vector2i, plan: Array[PlannedBuilding]) -> Array[Vector2i]:
	var nearest: Array[Vector2i] = []
	# Start from each cell along the side that faces this way.
	for x: int in range(footprint.position.x, footprint.end.x):
		for y: int in range(footprint.position.y, footprint.end.y):
			var cell := Vector2i(x, y) + direction
			if footprint.has_point(cell):
				continue
			var free: Array[Vector2i] = []
			while (
				free.size() <= GUIDE_REACH and BuildGrid.is_free(cell)
				and BuildGrid.site_at(cell) == null and not _is_planned(cell, plan)
			):
				free.append(cell)
				cell += direction
			if free.size() > GUIDE_REACH or not (_is_planned(cell, plan) or _has_defense(cell)):
				continue
			if free.is_empty():
				return []
			if nearest.is_empty() or free.size() < nearest.size():
				nearest = free
	return nearest


func _is_planned(cell: Vector2i, plan: Array[PlannedBuilding]) -> bool:
	for planned: PlannedBuilding in plan:
		if planned.footprint().has_point(cell):
			return true
	return false


## Length and price of a line or circle, over the cell under the cursor.
func _refresh_summary(plan: Array[PlannedBuilding]) -> void:
	_summary.shown_text = ""
	if not placer.is_drawing() or plan.is_empty():
		return
	var last: PlannedBuilding = plan.back()
	var wanted := 0
	var affordable := 0
	for planned: PlannedBuilding in plan:
		if planned.status == PlannedBuilding.Status.OK:
			affordable += 1
		elif planned.status == PlannedBuilding.Status.TOO_EXPENSIVE:
			wanted += 1
	wanted += affordable
	var text := "%d new: %s" % [
		wanted, Economy.describe(Economy.multiply(last.data.cost, wanted))
	]
	if wanted == 0:
		text = "Nothing to build"
	elif affordable < wanted:
		text += " (enough for %d)" % affordable
	if placer.drawn_angle() >= 0:
		text = "%d°, %s" % [placer.drawn_angle(), text]
	if placer.drawn_radius() > 0:
		text = "Radius %d, %s" % [placer.drawn_radius(), text]
	_summary.show_at(_floor_center(last) + Vector3(0.0, last.data.height + 0.9, 0.0), text)


func _refresh_extras(plan: Array[PlannedBuilding]) -> void:
	var data: BuildingData = null if plan.is_empty() else plan.back().data
	if data != _extras_data:
		_extras_data = data
		if _extras != null:
			_extras.queue_free()
			_extras = null
			_range = null
		if data != null:
			_extras = Node3D.new()
			_range = Selection.add_ability_marks(_extras, data, AttackAbility.of(data))
			add_child(_extras)
	if _extras != null:
		_extras.position = plan.back().center()
	if _range != null:
		_range.show_reach(plan.back().center(), _floor_center(plan.back()).y, true)
