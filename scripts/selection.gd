## Selection — click a building or a zombie to select it.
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

## At most one of these is set.
var building: Node3D = null
var unit: HordeUnit = null

var _marker: Node3D = null


func _ready() -> void:
	placer.building_removed.connect(_on_building_gone)
	BuildGrid.building_destroyed.connect(_on_building_gone)


func select_building(node: Node3D) -> void:
	_set_selection(node, null)


func select_unit(target: HordeUnit) -> void:
	_set_selection(null, target)


func clear() -> void:
	_set_selection(null, null)


func _process(_delta: float) -> void:
	if unit == null:
		return
	if unit.state == HordeUnit.State.DEAD:
		clear()
	elif _marker != null:
		_marker.position = _unit_ground_position(unit)


func _unhandled_input(event: InputEvent) -> void:
	# While placing, clicks and Esc belong to the placer.
	if placer.is_placing():
		return
	if event.is_action_pressed("build_cancel"):
		clear()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			_select_at(button.position)


func _select_at(screen_pos: Vector2) -> void:
	var clicked_building := placer.building_at_screen(screen_pos)
	var clicked_unit := unit_at_screen(screen_pos)
	if clicked_building != null and clicked_unit != null:
		# Whichever is nearer covers the other.
		var origin := camera.global_position
		var building_distance := placer.distance_to_building(clicked_building, screen_pos)
		if building_distance < origin.distance_to(_unit_ground_position(clicked_unit)):
			clicked_unit = null
	if clicked_unit != null:
		select_unit(clicked_unit)
	else:
		select_building(clicked_building)


## The nearest zombie drawn at a screen position, or null.
func unit_at_screen(screen_pos: Vector2) -> HordeUnit:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 200.0
	var found: HordeUnit = null
	var nearest := INF
	for candidate: HordeUnit in horde_manager.units:
		if candidate.state == HordeUnit.State.DEAD:
			continue
		var feet := _unit_ground_position(candidate)
		var head := feet + Vector3(0.0, candidate.data.height, 0.0)
		var points := Geometry3D.get_closest_points_between_segments(from, to, feet, head)
		if points[0].distance_to(points[1]) > candidate.data.radius + UNIT_CLICK_MARGIN:
			continue
		var distance := from.distance_squared_to(points[1])
		if distance < nearest:
			nearest = distance
			found = candidate
	return found


func _unit_ground_position(target: HordeUnit) -> Vector3:
	var pos := target.position + target.lateral_offset
	pos.y = 0.0
	return pos


func _set_selection(new_building: Node3D, new_unit: HordeUnit) -> void:
	if new_building == building and new_unit == unit:
		return
	building = new_building
	unit = new_unit
	if _marker != null:
		_marker.queue_free()
		_marker = null
	if building != null:
		var data: BuildingData = building.get_meta("building_data")
		_marker = _make_outline(Vector2(data.footprint), OWN_COLOR)
		if data.attack_damage > 0.0:
			_marker.add_child(make_ring(data.attack_range, 0.05, RANGE_COLOR))
		if data.extracts != "":
			_marker.add_child(make_reach_outline(data))
		_marker.position = Vector3(building.position.x, 0.0, building.position.z)
	elif unit != null:
		_marker = make_ring(unit.data.radius + 0.15, 0.06, ENEMY_COLOR)
		_marker.position = _unit_ground_position(unit)
	if _marker != null:
		add_child(_marker)
	changed.emit()


func _on_building_gone(node: Node3D, _data: BuildingData) -> void:
	if node == building:
		clear()


## A flat ring lying on the ground.
static func make_ring(radius: float, thickness: float, color: Color) -> Node3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 64
	mesh.ring_segments = 4
	return _make_marker(mesh, Vector3(0.0, MARKER_HEIGHT, 0.0), color)


## The edge of the area a building collects from.
static func make_reach_outline(data: BuildingData) -> Node3D:
	return _make_outline(Vector2(data.footprint) + Vector2.ONE * data.extract_reach * 2.0, RANGE_COLOR)


## Four bars around an area.
static func _make_outline(footprint: Vector2, color: Color) -> Node3D:
	var root := Node3D.new()
	var thickness := 0.12
	var half := footprint * 0.5 + Vector2.ONE * 0.12
	for side: float in [-1.0, 1.0]:
		var along_x := BoxMesh.new()
		along_x.size = Vector3(half.x * 2.0 + thickness, 0.06, thickness)
		root.add_child(_make_marker(along_x, Vector3(0.0, MARKER_HEIGHT, half.y * side), color))
		var along_z := BoxMesh.new()
		along_z.size = Vector3(thickness, 0.06, half.y * 2.0 + thickness)
		root.add_child(_make_marker(along_z, Vector3(half.x * side, MARKER_HEIGHT, 0.0), color))
	return root


static func _make_marker(mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var marker := MeshInstance3D.new()
	marker.mesh = mesh
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.position = at
	return marker
