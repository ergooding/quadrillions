## RoutePreview — while the player plans, shows the streams the next wave will form on
## its way to the Town Hall, as if the planned and unfinished buildings already
## stood and the walking ones had arrived. If there is no way in, it marks the building that enemies will
## break through.
##
## It lets a few bodies per enemy type run down a FlowField made for the planned
## layout. Enemies move by the same code, so it can't disagree with them.
class_name RoutePreview
extends Node3D

const SPACING: float = 1.7
const SPEED: float = 1.6
const MAX_ARROWS: int = 4096
## Lines per spawn point and enemy type.
const LINES: int = 5
## Bodies are moved in steps of this many seconds, for at most so many steps.
const TIME_STEP: float = 1.0 / 30.0
const MAX_STEPS: int = 3000
## Distance between the points kept of a line.
const POINT_SPACING: float = 0.4

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var horde_manager: HordeManager = null
var walking_buildings: WalkingBuildings = null
var construction: Construction = null

## The lines of all streams, and the color of each.
var routes: Array[PackedVector3Array] = []
var route_colors: Array[Color] = []
## The building enemies will attack because the way is closed: where it is, or an
## empty area if the way is open.
var breach: Rect2i = Rect2i()

## The calculation in the background, or -1.
var _task: int = -1
var _outdated: bool = false
var _working_on: Dictionary = {}
var _was_planning: bool = false
var _wave: int = -1
var _arrows: MultiMesh = null
var _phase: float = 0.0
var _breach_marker: Node3D = null
var _breach_label: MapLabel = null


func _ready() -> void:
	_arrows = MultiMesh.new()
	_arrows.transform_format = MultiMesh.TRANSFORM_3D
	_arrows.use_colors = true
	_arrows.mesh = _make_arrow()
	_arrows.instance_count = MAX_ARROWS
	_arrows.visible_instance_count = 0
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MultiMeshInstance3D.new()
	node.multimesh = _arrows
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

	_breach_label = MapLabel.create(camera, UiArt.RED)
	add_child(_breach_label)

	placer.plan_changed.connect(_request_refresh)
	BuildGrid.buildings_changed.connect(_request_refresh)
	walking_buildings.destinations_changed.connect(_request_refresh)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _request_refresh())
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: _request_refresh())
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _request_refresh())


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


## True while the player is working out what to build.
func is_planning() -> bool:
	return placer.is_placing() or get_tree().paused


func _process(delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_finish()
	var planning := is_planning()
	visible = planning
	if planning != _was_planning:
		_was_planning = planning
		if planning:
			_request_refresh()
		else:
			_clear()
	if not planning:
		return
	var wave := horde_manager.get_wave_spawner().current_wave_index()
	if wave != _wave:
		_wave = wave
		_request_refresh()
	_phase = fmod(_phase + SPEED * delta, SPACING)
	_draw_routes()


func _clear() -> void:
	routes = []
	_set_breach(Rect2i())


# ---------------------------------------------------------------------------
# Working out the route
# ---------------------------------------------------------------------------

func _request_refresh() -> void:
	if not is_planning():
		return
	if _outdated:
		return
	_outdated = true
	# Wait until every building of a line has been added.
	if _task < 0:
		_start.call_deferred()


func _start() -> void:
	if not _outdated or _task >= 0 or not is_inside_tree():
		return
	_outdated = false
	if BuildGrid.get_unique("town_hall") == null:
		return
	var layout := FlowLayout.standing(walking_buildings.ordered_buildings())
	# Whole footprints by cell, to mark the building that is attacked.
	var footprints: Dictionary = {}
	for cell: Vector2i in BuildGrid.occupied_cells():
		var building := BuildGrid.get_building(cell)
		var data: BuildingData = building.get_meta("building_data")
		footprints[cell] = BuildGrid.footprint_at(building.position, data.footprint)
	var plan := placer.plan.filter(func(planned: PlannedBuilding) -> bool:
		return planned.status == PlannedBuilding.Status.OK)
	plan.append_array(construction.planned())
	plan.append_array(walking_buildings.planned())
	for planned: PlannedBuilding in plan:
		layout.add_planned(planned)
		var area := Rect2i(planned.cell, planned.data.footprint)
		for x: int in range(area.size.x):
			for y: int in range(area.size.y):
				footprints[planned.cell + Vector2i(x, y)] = area

	var spawner := horde_manager.get_wave_spawner()
	var streams: Array[Dictionary] = []
	for enemy: EnemyData in spawner.current_enemy_types():
		var starts: Array[Vector3] = []
		for spawn: SpawnPoint in spawner.current_spawns():
			starts.append_array(spawn.sample_positions(LINES))
		streams.append({
			"ground": horde_manager.ground_for(enemy), "starts": starts, "color": enemy.route_color,
			"speed": (enemy.min_speed + enemy.max_speed) * 0.5, "reach": enemy.attack_range,
			"lines": [], "ends": [],
		})
	_working_on = {"layout": layout, "footprints": footprints, "streams": streams}
	_task = WorkerThreadPool.add_task(_follow_streams.bind(layout, streams))


## Runs in the background, so it only touches what it is given.
static func _follow_streams(layout: FlowLayout, streams: Array[Dictionary]) -> void:
	for stream: Dictionary in streams:
		var field := FlowField.new(stream.ground, layout)
		for start: Vector3 in stream.starts:
			var body := FlowBody.new()
			body.position = start
			body.speed = stream.speed
			var line := PackedVector3Array([start])
			for i: int in range(MAX_STEPS):
				var ahead := field.building_ahead(body.position)
				if ahead.x >= 0 and _distance_to_cell(body.position, ahead) <= stream.reach:
					if not field.is_open(body.position):
						stream.ends.append(ahead)
					break
				field.step(body, TIME_STEP)
				if line[-1].distance_squared_to(body.position) >= POINT_SPACING * POINT_SPACING:
					line.append(body.position)
			line.append(body.position)
			stream.lines.append(line)


static func _distance_to_cell(at: Vector3, cell: Vector2i) -> float:
	var spot := Vector2(at.x, at.z)
	return spot.distance_to(spot.clamp(Vector2(cell), Vector2(cell + Vector2i.ONE)))


func _finish() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if is_planning() and not _outdated:
		routes = []
		route_colors = []
		# Mark the building that most lines end at.
		var hits: Dictionary = {}
		var most := Rect2i()
		for stream: Dictionary in _working_on.streams:
			for line: PackedVector3Array in stream.lines:
				routes.append(line)
				route_colors.append(stream.color)
			for cell: Vector2i in stream.ends:
				var area: Rect2i = _working_on.footprints[cell]
				hits[area] = hits.get(area, 0) + 1
				if hits[area] > hits.get(most, 0):
					most = area
		_set_breach(most)
	_working_on = {}
	if _outdated:
		_start()


# ---------------------------------------------------------------------------
# Showing it
# ---------------------------------------------------------------------------

func _draw_routes() -> void:
	var count := 0
	for line: int in range(routes.size()):
		var route := routes[line]
		var next := _phase   # distance into the current stretch of the next arrow
		for i: int in range(route.size() - 1):
			var from := Vector3(route[i].x, 0.07, route[i].z)
			var to := Vector3(route[i + 1].x, 0.07, route[i + 1].z)
			var length := from.distance_to(to)
			if length < 0.001:
				continue
			var basis := Basis.looking_at(to - from)
			while next < length and count < MAX_ARROWS:
				_arrows.set_instance_transform(count, Transform3D(basis, from.lerp(to, next / length)))
				_arrows.set_instance_color(count, route_colors[line])
				count += 1
				next += SPACING
			next -= length
	_arrows.visible_instance_count = count


func _set_breach(area: Rect2i) -> void:
	if area == breach:
		return
	breach = area
	if _breach_marker != null:
		_breach_marker.queue_free()
		_breach_marker = null
	_breach_label.shown_text = ""
	if not area.has_area():
		return
	_breach_marker = Selection.make_outline(Vector2(area.size), Selection.ENEMY_COLOR)
	_breach_marker.position = BuildGrid.cell_to_world_center(area.position, area.size)
	add_child(_breach_marker)
	_breach_label.show_at(
		_breach_marker.position + Vector3(0.0, 0.0, -1.6), "No way in: they break through here"
	)


## A flat arrowhead pointing along -Z.
func _make_arrow() -> ArrayMesh:
	var points := PackedVector3Array([
		Vector3(0.0, 0.0, -0.36), Vector3(0.30, 0.0, 0.20), Vector3(0.0, 0.0, 0.04),
		Vector3(0.0, 0.0, -0.36), Vector3(0.0, 0.0, 0.04), Vector3(-0.30, 0.0, 0.20),
	])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
