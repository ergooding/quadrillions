## Selection — click a building, a zombie or one of your units to select it.
## Keeps the current selection, marks it on the ground, and lets go of it when
## the thing is removed or killed.
class_name Selection
extends Node3D

## Emitted when something else, or nothing, becomes selected.
signal changed

const OWN_COLOR := Color(0.3, 1.0, 0.3)
const ENEMY_COLOR := Color(1.0, 0.25, 0.2)
const RANGE_COLOR := Color(1.0, 0.85, 0.35)
const MARKER_HEIGHT: float = 0.04
## Extra room around a zombie when clicking, in world units.
const UNIT_CLICK_MARGIN: float = 0.25

# Injected by main.gd before add_child.
var camera: Camera3D = null
var placer: BuildingPlacer = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var training: Training = null

## At most one of these is set.
var building: Node3D = null
var unit: HordeUnit = null
var own_unit: PlayerUnit = null

var _marker: Node3D = null
## Shows how far the selected building or unit can shoot, if it can.
var _range: RangeOutline = null
## Stands where the selected building's units gather.
var _flag: Node3D = null


func _ready() -> void:
	placer.building_removed.connect(_on_building_gone.unbind(1))
	BuildGrid.building_destroyed.connect(_on_building_gone)
	BuildGrid.building_registered.connect(_on_building_registered)
	# The next level may reach further.
	BuildGrid.building_upgraded.connect(
		func(node: Node3D, _old_data: BuildingData, _data: BuildingData) -> void:
			if node == building:
				_show_marks())
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _update_range(true))


func select_building(node: Node3D) -> void:
	_set_selection(node, null, null)


func select_unit(target: HordeUnit) -> void:
	_set_selection(null, target, null)


func select_own_unit(target: PlayerUnit) -> void:
	_set_selection(null, null, target)


func clear() -> void:
	_set_selection(null, null, null)


func _process(_delta: float) -> void:
	if _flag != null:
		_flag.position = training.rally_of(building)
	if building != null:
		_marker.position = Vector3(building.position.x, 0.0, building.position.z)
	elif unit != null:
		if unit.state == HordeUnit.State.DEAD:
			clear()
		else:
			_marker.position = unit.drawn_position()
	elif own_unit != null:
		if not own_unit.is_alive():
			clear()
		else:
			_marker.position = own_unit.position
	_update_range()


func _update_range(ground_changed: bool = false) -> void:
	if _range == null:
		return
	if building != null:
		_range.show_reach(building.position, Terrain.floor_height(building), ground_changed)
	elif own_unit != null:
		_range.show_reach(
			own_unit.position, Terrain.ground_height(own_unit.position), ground_changed
		)


func _unhandled_input(event: InputEvent) -> void:
	# While placing, clicks belong to the placer.
	if placer.is_placing():
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_select_at(button.position)


func _select_at(screen_pos: Vector2) -> void:
	# Whichever is nearest covers the others.
	var clicked_building := placer.building_at_screen(screen_pos)
	var nearest := INF
	if clicked_building != null:
		nearest = placer.distance_to_building(clicked_building, screen_pos)
	var clicked_unit: HordeUnit = null
	for candidate: HordeUnit in horde_manager.units:
		if candidate.state == HordeUnit.State.DEAD:
			continue
		var distance := _distance_to_unit(
			screen_pos, Terrain.lift(candidate.drawn_position()), candidate.data.radius, candidate.data.height
		)
		if distance < nearest:
			nearest = distance
			clicked_unit = candidate
	var clicked_own_unit: PlayerUnit = null
	for candidate: PlayerUnit in unit_manager.units:
		var distance := _distance_to_unit(
			screen_pos, Terrain.lift(candidate.position), candidate.data.radius, candidate.data.height
		)
		if distance < nearest:
			nearest = distance
			clicked_own_unit = candidate

	if clicked_own_unit != null:
		select_own_unit(clicked_own_unit)
	elif clicked_unit != null:
		select_unit(clicked_unit)
	else:
		select_building(clicked_building)


## Distance from the camera to a unit drawn at a screen position, or INF if it
## is somewhere else.
func _distance_to_unit(screen_pos: Vector2, feet: Vector3, radius: float, height: float) -> float:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 400.0
	var head := feet + Vector3(0.0, height, 0.0)
	var points := Geometry3D.get_closest_points_between_segments(from, to, feet, head)
	if points[0].distance_to(points[1]) > radius + UNIT_CLICK_MARGIN:
		return INF
	return from.distance_to(points[1])


func _set_selection(new_building: Node3D, new_unit: HordeUnit, new_own_unit: PlayerUnit) -> void:
	if new_building == building and new_unit == unit and new_own_unit == own_unit:
		return
	building = new_building
	unit = new_unit
	own_unit = new_own_unit
	_show_marks()
	changed.emit()


## Mark the selected thing on the ground, in place of what was marked before.
func _show_marks() -> void:
	for old: Node3D in [_marker, _flag]:
		if old != null:
			old.queue_free()
	_marker = null
	_range = null
	_flag = null
	if building != null:
		var data: BuildingData = building.get_meta("building_data")
		_marker = make_outline(Vector2(data.footprint), OWN_COLOR)
		_range = add_ability_marks(_marker, data)
		if TrainAbility.of(data) != null and not BuildGrid.is_site(building):
			_add_flag()
		_marker.position = Vector3(building.position.x, 0.0, building.position.z)
	elif unit != null:
		_marker = make_ring(unit.data.radius + 0.15, 0.06, ENEMY_COLOR)
		_marker.position = unit.drawn_position()
	elif own_unit != null:
		_marker = make_ring(own_unit.data.radius + 0.15, 0.06, OWN_COLOR)
		_range = add_ability_marks(_marker, own_unit.data)
		_marker.position = own_unit.position
	if _marker != null:
		add_child(_marker)
	_update_range()


## A selected site has been finished.
func _on_building_registered(node: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	if node == building and TrainAbility.of(data) != null and _flag == null:
		_add_flag()


func _on_building_gone(node: Node3D, _data: BuildingData) -> void:
	if node == building:
		clear()


func _add_flag() -> void:
	_flag = _make_flag()
	_flag.position = training.rally_of(building)
	add_child(_flag)


## A flag on a pole, with a ring at its foot.
func _make_flag() -> Node3D:
	var root := make_ring(0.35, 0.05, OWN_COLOR)
	var pole := BoxMesh.new()
	pole.size = Vector3(0.07, 1.8, 0.07)
	root.add_child(_make_marker(pole, Vector3(0.0, 0.9, 0.0), Color(0.8, 0.8, 0.75)))
	var cloth := BoxMesh.new()
	cloth.size = Vector3(0.75, 0.42, 0.04)
	root.add_child(_make_marker(cloth, Vector3(0.4, 1.55, 0.0), OWN_COLOR))
	return root


## A ring lying on the ground. Markers stay at y = 0 and are drawn at the ground's height.
static func make_ring(radius: float, thickness: float, color: Color) -> Node3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 64
	mesh.ring_segments = 4
	return _make_marker(mesh, Vector3(0.0, MARKER_HEIGHT, 0.0), color)


## Show the area a building or unit collects from, and how far it can shoot. Returns
## the outline for the latter, which still has to be told where it is, or null.
static func add_ability_marks(marker: Node3D, data: EntityData) -> RangeOutline:
	var outline: RangeOutline = null
	var attack := AttackAbility.of(data)
	if attack != null and attack.is_ranged():
		outline = RangeOutline.new(attack, RANGE_COLOR)
		marker.add_child(outline)
	var extract := ExtractAbility.of(data)
	if extract != null and data is BuildingData:
		var footprint := Vector2((data as BuildingData).footprint)
		marker.add_child(make_outline(footprint + Vector2.ONE * extract.reach * 2.0, RANGE_COLOR))
	return outline


## Four bars around an area.
static func make_outline(footprint: Vector2, color: Color) -> Node3D:
	var root := Node3D.new()
	var thickness := 0.12
	var half := footprint * 0.5 + Vector2.ONE * 0.12
	for side: float in [-1.0, 1.0]:
		var along_x := BoxMesh.new()
		along_x.size = Vector3(half.x * 2.0 + thickness, 0.06, thickness)
		along_x.subdivide_width = ceili(half.x * 2.0) * 4
		root.add_child(_make_marker(along_x, Vector3(0.0, MARKER_HEIGHT, half.y * side), color))
		var along_z := BoxMesh.new()
		along_z.size = Vector3(thickness, 0.06, half.y * 2.0 + thickness)
		along_z.subdivide_depth = ceili(half.y * 2.0) * 4
		root.add_child(_make_marker(along_z, Vector3(half.x * side, MARKER_HEIGHT, 0.0), color))
	return root


static func _make_marker(mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.mesh = mesh
	marker.material_override = Terrain.marker_material(color)
	marker.extra_cull_margin = 20.0
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.position = at
	return marker
