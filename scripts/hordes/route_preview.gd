## RoutePreview — while the player plans, shows the streams the next wave will form on
## its way to the Town Hall, as if the planned and unfinished buildings already
## stood, the walking ones and the units that close the way had arrived, and walls were lowered or
## raised as ordered. If there is no way
## in, it marks what enemies will break through.
##
## It lets a few bodies per enemy type run down a FlowField made for the planned
## layout. Enemies move by the same code, so it can't disagree with them.
##
## It never shows streams from settlements that the player hasn't found, nor what they would
## attack. has_hidden_part says that some are missing, and the HUD tells the player.
class_name RoutePreview
extends Node3D

const SPACING: float = 1.7
const SPEED: float = 1.6
const MAX_ARROWS: int = 16384
## Numbers per arrow in the buffer of a MultiMesh: its transform, its color and its custom data.
const ARROW_NUMBERS: int = 20
## Lines per place and enemy type, each in another lane. With many places and types there are
## fewer of each, for about MOST_LINES together.
const LINES: int = 7
const LEAST_LINES: int = 1
const MOST_LINES: int = 80
## Bodies are moved in steps of this many seconds, for at most so many steps.
const TIME_STEP: float = 1.0 / 30.0
const MAX_STEPS: int = 6000

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var horde_manager: HordeManager = null
var walking_buildings: WalkingBuildings = null
var construction: Construction = null
var unit_manager: UnitManager = null
var lowering: Lowering = null
var vision: Vision = null

## The lines of all streams, and the color of each.
var routes: Array[PackedVector3Array] = []
var route_colors: Array[Color] = []
## The building enemies will attack because the way is closed: where it is, or an
## empty area if the way is open.
var breach: Rect2i = Rect2i()
## True if others get in, and only the large ones have too little room.
var is_only_narrow: bool = false
## The other buildings that enemies go for before the Town Hall.
var targets: Array[Rect2i] = []

## The calculation in the background, or -1.
var _task: int = -1
var _outdated: bool = false
var _working_on: Dictionary = {}
var _was_planning: bool = false
## More places enemies come from, as {"enemy": EnemyData, "at": Vector3}.
var _extra_starts: Array[Dictionary] = []
var _wave: WaveData = null
var _arrows: MultiMesh = null
var _arrow_material: ShaderMaterial = null
var _phase: float = 0.0
var _breach_marker: Node3D = null
var _breach_label: MapLabel = null
var _target_markers: Array[Node3D] = []
var _target_label: MapLabel = null


func _ready() -> void:
	_arrows = MultiMesh.new()
	_arrows.transform_format = MultiMesh.TRANSFORM_3D
	_arrows.use_colors = true
	_arrows.use_custom_data = true
	_arrows.mesh = _make_arrow()
	_arrow_material = ShaderMaterial.new()
	_arrow_material.shader = preload("res://scripts/hordes/route_arrows.gdshader")
	Terrain.drape(_arrow_material)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _arrows
	node.material_override = _arrow_material
	node.extra_cull_margin = 20.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

	_breach_label = MapLabel.create(camera, UiArt.RED)
	add_child(_breach_label)
	_target_label = MapLabel.create(camera, UiArt.RED)
	add_child(_target_label)

	placer.plan_changed.connect(_request_refresh)
	horde_manager.native_buildings.destroyed.connect(
		func(_building: NativeBuilding) -> void: _request_refresh())
	horde_manager.get_wave_spawner().others_warned.connect(_request_refresh)
	vision.settlement_found.connect(func(_settlement: Settlement) -> void: _request_refresh())
	BuildGrid.buildings_changed.connect(_request_refresh)
	BuildGrid.stands_changed.connect(_request_refresh)
	Progress.changed.connect(_request_refresh)
	unit_manager.stands_planned.connect(_request_refresh)
	walking_buildings.destinations_changed.connect(_request_refresh)
	lowering.orders_changed.connect(_request_refresh)
	BuildGrid.site_added.connect(
		func(_building: Node3D, _data: BuildingData, _cell: Vector2i) -> void: _request_refresh())
	BuildGrid.building_upgraded.connect(
		func(_building: Node3D, _old: BuildingData, _data: BuildingData) -> void: _request_refresh())
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _request_refresh())
	BuildGrid.site_changed.connect(
		func(_building: Node3D, _data: BuildingData) -> void: _request_refresh())


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)


## True while the player is working out what to build.
func is_planning() -> bool:
	return placer.is_placing() or get_tree().paused or unit_manager.trial != null


## True if a part of the current or next wave sets out from where the player hasn't been.
func has_hidden_part() -> bool:
	var spawner := horde_manager.get_wave_spawner()
	return spawner.enabled and not spawner.waits_for_contact and not spawner.is_done() and (
		spawner.current_senders().any(func(sender: NativeBuilding) -> bool:
			return not sender.settlement.is_revealed))


## Show where enemies go from these places too. The streams from the settlements are
## left out if there are any and the waves are off.
func show_extra_starts(starts: Array[Dictionary]) -> void:
	_extra_starts = starts
	_request_refresh()


func _process(delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_group_task_completed(_task):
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
	var wave := horde_manager.get_wave_spawner().current_wave()
	if wave != _wave:
		_wave = wave
		_request_refresh()
	_phase = fmod(_phase + SPEED * delta, SPACING)
	_arrow_material.set_shader_parameter("phase", _phase / SPACING)


func _clear() -> void:
	routes = []
	_show_arrows(PackedFloat32Array())
	_set_breach(Rect2i(), false)
	_set_targets([])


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
	# Whole footprints by cell, to mark the building that is attacked.
	var footprints: Dictionary = {}
	for cell: Vector2i in BuildGrid.occupied_cells():
		var building := BuildGrid.get_building(cell)
		footprints[cell] = BuildGrid.footprint_at(building.position, BuildGrid.size_of(building))
	var plan := placer.plan.filter(func(planned: PlannedBuilding) -> bool:
		return planned.status == PlannedBuilding.Status.OK)
	plan.append_array(construction.planned())
	plan.append_array(walking_buildings.planned())
	var stands := unit_manager.planned_stands()
	var digging: Dictionary = {} if unit_manager.trial == null else unit_manager.trial.posts
	var layout := FlowLayout.create(
		walking_buildings.ordered_buildings(), plan, stands, digging,
		lowering.planned_lowered())
	# An army that digs in is marked as a whole.
	var areas: Dictionary = {}   # PlayerUnit or Camp -> Rect2i
	for unit: PlayerUnit in stands:
		var whose: RefCounted = _marked_as(unit)
		var area := StandPlanner.bounds_of(stands[unit])
		areas[whose] = areas[whose].merge(area) if areas.has(whose) else area
	for unit: PlayerUnit in stands:
		for cell: Vector2i in stands[unit]:
			footprints[cell] = areas[_marked_as(unit)]
	for planned: PlannedBuilding in plan:
		var area := planned.footprint()
		for x: int in range(area.size.x):
			for y: int in range(area.size.y):
				footprints[planned.cell + Vector2i(x, y)] = area

	var spawner := horde_manager.get_wave_spawner()
	var streams: Array[Dictionary] = []
	var starts_of: Dictionary = {}   # EnemyData -> Array of Vector3, so many for each place
	var places := _extra_starts.size()
	var senders: Array[NativeBuilding] = []
	if spawner.enabled or _extra_starts.is_empty():
		senders = spawner.current_senders().filter(func(sender: NativeBuilding) -> bool:
			return sender.settlement.is_revealed)
		places += spawner.current_enemy_types().size() * senders.size()
	var lines := clampi(MOST_LINES / maxi(places, 1), LEAST_LINES, LINES)
	if not senders.is_empty():
		for enemy: EnemyData in spawner.current_enemy_types():
			starts_of[enemy] = []
			for sender: NativeBuilding in senders:
				starts_of[enemy].append_array(Settlement.sample_positions(sender, lines))
	for extra: Dictionary in _extra_starts:
		if not starts_of.has(extra.enemy):
			starts_of[extra.enemy] = []
		for i: int in range(lines):
			starts_of[extra.enemy].append(extra.at)
	for enemy: EnemyData in starts_of:
		var starts: Array = starts_of[enemy]
		streams.append({
			"ground": horde_manager.ground_for(enemy), "starts": starts, "color": enemy.route_color,
			"speed": MoveAbility.of(enemy).speed, "reach": AttackAbility.of(enemy).reach,
			"lanes": lines, "lines": [], "ends": [], "targets": [], "needs_gap": enemy.needs_gap,
			"arrows": PackedFloat32Array(),
		})
	_working_on = {"layout": layout, "footprints": footprints, "streams": streams}
	if streams.is_empty():
		_clear()
		return
	_task = WorkerThreadPool.add_group_task(_follow_stream.bind(
		layout, streams, spawner.crowds_of(spawner.current_wave())
	), streams.size(), -1, true)


## Runs in the background, so it only touches what it is given.
static func _follow_stream(
		number: int, layout: FlowLayout, streams: Array[Dictionary],
		crowds: Array[Dictionary]) -> void:
	var at := Telemetry.now()
	var stream := streams[number]
	var field := FlowField.new(stream.ground, layout, crowds)
	var lanes: int = stream.lanes
	for i: int in range(stream.starts.size()):
		var start: Vector3 = stream.starts[i]
		var lane := i % lanes
		# The spill is in another order, so that those who go around a crowd are in different lanes.
		var line := field.follow(
			start, float(lane) / lanes, (lane * 3 % LINES % lanes + 0.5) / lanes, stream.speed,
			stream.reach, TIME_STEP, MAX_STEPS)
		if line.end.x >= 0:
			if layout.targets.has(line.end.y * BuildGrid.GRID_SIZE + line.end.x):
				stream.targets.append(line.end)
			elif line.is_shut_in:
				stream.ends.append(line.end)
		stream.lines.append(line.points)
		stream.arrows.append_array(_arrows_along(line.points, stream.color))
	Telemetry.note("route preview, in the background", at)


## Whose area a unit belongs to: its army's if it digs in, or else its own.
func _marked_as(unit: PlayerUnit) -> RefCounted:
	if unit_manager.trial != null and unit_manager.trial.posts.has(unit):
		return unit_manager.trial.camp
	return unit if unit.camp == null else unit.camp


func _finish() -> void:
	WorkerThreadPool.wait_for_group_task_completion(_task)
	_task = -1
	if is_planning() and not _outdated:
		routes = []
		route_colors = []
		# Mark the building that most lines end at.
		var hits: Dictionary = {}
		var most := Rect2i()
		var aimed: Dictionary = {}
		var small_ones_shut_in := false
		var large_ones_shut_in := false
		var arrows := PackedFloat32Array()
		for stream: Dictionary in _working_on.streams:
			for line: PackedVector3Array in stream.lines:
				routes.append(line)
				route_colors.append(stream.color)
			arrows.append_array(stream.arrows)
			if not stream.ends.is_empty():
				if stream.needs_gap > 1:
					large_ones_shut_in = true
				else:
					small_ones_shut_in = true
			for cell: Vector2i in stream.ends:
				var area: Rect2i = _working_on.footprints[cell]
				hits[area] = hits.get(area, 0) + 1
				if hits[area] > hits.get(most, 0):
					most = area
			for cell: Vector2i in stream.targets:
				var area: Rect2i = _working_on.footprints[cell]
				aimed[area] = aimed.get(area, 0) + 1
		_show_arrows(arrows)
		_set_breach(most, large_ones_shut_in and not small_ones_shut_in)
		var most_first := aimed.keys()
		most_first.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return aimed[a] > aimed[b])
		_set_targets(most_first)
	_working_on = {}
	if _outdated:
		_start()


# ---------------------------------------------------------------------------
# Showing it
# ---------------------------------------------------------------------------

func _show_arrows(arrows: PackedFloat32Array) -> void:
	var count := mini(arrows.size() / ARROW_NUMBERS, MAX_ARROWS)
	_arrows.instance_count = count
	if count > 0:
		_arrows.buffer = arrows.slice(0, count * ARROW_NUMBERS)


## The arrows on a line, as they go into the buffer of the MultiMesh. Each gets its whole way to
## where the next one starts, so that route_arrows.gdshader can move it and nothing has to be done
## per arrow and frame. Runs in the background.
static func _arrows_along(route: PackedVector3Array, color: Color) -> PackedFloat32Array:
	# Where the line is at every half of SPACING, and once after its end, straight on.
	const HALF: float = SPACING * 0.5
	var spots := PackedVector2Array()
	var total := 0.0
	var next := 0.0   # distance into the current stretch of the next spot
	var last_way := Vector2.ZERO
	for i: int in range(route.size() - 1):
		var from := Vector2(route[i].x, route[i].z)
		var to := Vector2(route[i + 1].x, route[i + 1].z)
		var length := from.distance_to(to)
		if length < 0.001:
			continue
		last_way = (to - from) / length
		while next < length:
			spots.append(from + last_way * next)
			next += HALF
		next -= length
		total += length
	var result := PackedFloat32Array()
	if spots.is_empty():
		return result
	var count := (spots.size() + 1) / 2
	var end := Vector2(route[-1].x, route[-1].z)
	for i: int in range(2):
		spots.append(end + last_way * (next + HALF * i))
	result.resize(count * ARROW_NUMBERS)
	for i: int in range(count):
		var at := spots[i * 2]
		var middle := spots[i * 2 + 1] - at
		var goal := spots[i * 2 + 2] - at
		var n := i * ARROW_NUMBERS
		result[n] = 1.0
		result[n + 3] = at.x
		result[n + 5] = 1.0
		result[n + 7] = 0.07
		result[n + 10] = 1.0
		result[n + 11] = at.y
		result[n + 12] = color.r
		result[n + 13] = color.g
		result[n + 14] = color.b
		result[n + 15] = minf((total - i * SPACING) / SPACING, 1.0)
		result[n + 16] = middle.x
		result[n + 17] = middle.y
		result[n + 18] = goal.x
		result[n + 19] = goal.y
	return result


func _set_breach(area: Rect2i, only_narrow: bool) -> void:
	if area == breach and only_narrow == is_only_narrow:
		return
	breach = area
	is_only_narrow = only_narrow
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
		Terrain.lift(_breach_marker.position + Vector3(0.0, 0.0, -1.6)),
		"Too narrow for the large ones: they break through here" if only_narrow else (
			"No way in: they break through here")
	)


## Outline what enemies go for, with a note at the first.
func _set_targets(areas: Array) -> void:
	if areas == targets:
		return
	targets.assign(areas)
	for marker: Node3D in _target_markers:
		marker.queue_free()
	_target_markers.clear()
	_target_label.shown_text = ""
	for area: Rect2i in targets:
		var marker := Selection.make_outline(Vector2(area.size), Selection.ENEMY_COLOR)
		marker.position = BuildGrid.cell_to_world_center(area.position, area.size)
		add_child(marker)
		_target_markers.append(marker)
	if not targets.is_empty():
		_target_label.show_at(
			Terrain.lift(_target_markers[0].position + Vector3(0.0, 0.0, -1.6)), "They attack this first"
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
