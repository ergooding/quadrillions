## RoutePreview — while the player plans, shows the way the next wave will take to
## the Town Hall, as if the planned and unfinished buildings already stood and the
## walking ones had arrived. If there is no way in, it marks the building that zombies will break through.
##
## It bakes a second navmesh with the engine's own settings and asks that for the
## route, so it follows the same rules as the zombies do.
class_name RoutePreview
extends Node3D

const COLOR := Color(1.0, 0.36, 0.16)
const SPACING: float = 1.3
const SPEED: float = 1.6
const MAX_ARROWS: int = 1024

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var horde_manager: HordeManager = null
var walking_buildings: WalkingBuildings = null
var construction: Construction = null

## One route for each place the next wave comes from.
var routes: Array[PackedVector3Array] = []
## The building zombies will attack because the way is closed: where it is, or an
## empty area if the way is open.
var breach: Rect2i = Rect2i()

var _map: RID
var _region: RID
var _navmesh: NavigationMesh = null
var _baking: bool = false
var _outdated: bool = false
var _was_planning: bool = false
var _wave: int = -1
## The planned, unfinished and walking buildings the current bake includes.
var _baked_plan: Array[PlannedBuilding] = []

var _arrows: MultiMesh = null
var _phase: float = 0.0
var _breach_marker: Node3D = null
var _breach_label: MapLabel = null


func _ready() -> void:
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)

	_arrows = MultiMesh.new()
	_arrows.transform_format = MultiMesh.TRANSFORM_3D
	_arrows.mesh = _make_arrow()
	_arrows.instance_count = MAX_ARROWS
	_arrows.visible_instance_count = 0
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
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
	BuildGrid.site_removed.connect(func(_building: Node3D) -> void: _request_refresh())


func _exit_tree() -> void:
	NavigationServer3D.free_rid(_region)
	NavigationServer3D.free_rid(_map)


## True while the player is working out what to build.
func is_planning() -> bool:
	return placer.is_placing() or get_tree().paused


func _process(delta: float) -> void:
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
	if _baking:
		_outdated = true
		return
	_baking = true
	_outdated = false
	# Wait until every building of a line has been added.
	_bake.call_deferred()


func _bake() -> void:
	var region := NavManager.nav_region
	if region == null or not is_inside_tree():
		_baking = false
		return
	var source := NavigationMeshSourceGeometryData3D.new()
	# Leave out the buildings that are about to walk away.
	var leaving := walking_buildings.ordered_buildings()
	var layers := leaving.map(func(building: StaticBody3D) -> int: return building.collision_layer)
	for building: StaticBody3D in leaving:
		building.collision_layer = 0
	NavigationServer3D.parse_source_geometry_data(region.navigation_mesh, source, region)
	for i: int in range(leaving.size()):
		(leaving[i] as StaticBody3D).collision_layer = layers[i]
	_baked_plan = placer.plan.filter(func(planned: PlannedBuilding) -> bool:
		return planned.status == PlannedBuilding.Status.OK)
	_baked_plan.append_array(construction.planned())
	_baked_plan.append_array(walking_buildings.planned())
	for planned: PlannedBuilding in _baked_plan:
		var box := BoxMesh.new()
		box.size = Vector3(planned.data.footprint.x, planned.data.height, planned.data.footprint.y)
		# The source is relative to the region, which sits at the origin.
		source.add_mesh_array(box.get_mesh_arrays(), Transform3D(
			Basis.IDENTITY, planned.center() + Vector3(0.0, planned.data.height * 0.5, 0.0)
		))
	_navmesh = region.navigation_mesh.duplicate()
	NavigationServer3D.map_set_cell_size(_map, _navmesh.cell_size)
	NavigationServer3D.map_set_cell_height(_map, _navmesh.cell_height)
	NavigationServer3D.bake_from_source_geometry_data_async(_navmesh, source, _on_baked)


func _on_baked() -> void:
	_baking = false
	if not is_inside_tree():
		return
	if is_planning():
		NavigationServer3D.region_set_navigation_mesh(_region, _navmesh)
		NavigationServer3D.map_force_update(_map)
		_find_routes()
	if _outdated:
		_request_refresh()


func _find_routes() -> void:
	routes = []
	var found_breach := Rect2i()
	var town_hall := BuildGrid.get_unique("town_hall")
	if town_hall != null:
		for cell: Vector2i in horde_manager.get_wave_spawner().current_spawn_cells():
			var start := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
			var route := NavigationServer3D.map_get_path(_map, start, town_hall.position, true)
			if route.is_empty():
				continue
			routes.append(route)
			if not _reaches(route, town_hall):
				found_breach = _building_attacked_from(route[-1])
	_set_breach(found_breach)


## A route that is closed off ends at the closest point zombies can get to.
func _reaches(route: PackedVector3Array, building: Node3D) -> bool:
	var data: BuildingData = building.get_meta("building_data")
	var size := Vector2(data.footprint)
	var area := Rect2(Vector2(building.position.x, building.position.z) - size * 0.5, size)
	return area.grow(1.0).has_point(Vector2(route[-1].x, route[-1].z))


## The footprint of the building, standing or planned, that zombies pick when
## they are stuck at a spot. Matches HordeManager.find_nearest_building().
func _building_attacked_from(at: Vector3) -> Rect2i:
	at.y = 0.0
	var best := Rect2i()
	var best_distance := INF
	var standing := horde_manager.find_nearest_building(at)
	if standing != null:
		var data: BuildingData = standing.get_meta("building_data")
		best = BuildGrid.footprint_at(standing.position, data.footprint)
		best_distance = at.distance_squared_to(standing.position)
	var from := BuildGrid.world_to_cell(at)
	var reach := HordeManager.BLOCKED_SEARCH_RADIUS
	var searched := Rect2i(from, Vector2i.ONE).grow(reach)
	for planned: PlannedBuilding in _baked_plan:
		var footprint := Rect2i(planned.cell, planned.data.footprint)
		var distance := at.distance_squared_to(planned.center())
		if searched.intersects(footprint) and distance < best_distance:
			best = footprint
			best_distance = distance
	return best


# ---------------------------------------------------------------------------
# Showing it
# ---------------------------------------------------------------------------

func _draw_routes() -> void:
	var count := 0
	for route: PackedVector3Array in routes:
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
		_breach_marker.position + Vector3(0.0, 0.0, -1.6), "No way in: zombies attack here"
	)


## A flat arrowhead pointing along -Z.
func _make_arrow() -> ArrayMesh:
	var points := PackedVector3Array([
		Vector3(0.0, 0.0, -0.48), Vector3(0.42, 0.0, 0.24), Vector3(0.0, 0.0, 0.05),
		Vector3(0.0, 0.0, -0.48), Vector3(0.0, 0.0, 0.05), Vector3(-0.42, 0.0, 0.24),
	])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
