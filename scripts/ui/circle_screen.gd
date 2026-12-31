## CircleScreen — the start of a run: all of the map is under mist, and the player clicks where
## the circle goes down in which the Town Hall can land. main.gd then lets the natives settle
## away from it, makes the rest of the map and lifts the mist from the circle. LandingScreen
## goes on from there.
class_name CircleScreen
extends Node3D

## Emitted when the circle is down, with the cell in its middle.
signal dropped(middle: Vector2i)
## The player doesn't want to play this map.
signal leave_requested

const PANEL_HEIGHT: float = 204.0
const HINT := (
	"Nobody has seen this land yet. Click to bring the yellow circle down. You will see what is"
	+ " inside it, and the Town Hall has to land there.")
## How far away the camera is.
const OVERVIEW: float = 125.0
const COLOR := Color(1.0, 0.78, 0.25)
const BORDER_COLOR := Color(0.55, 0.62, 0.66, 0.8)
const THICKNESS: float = 0.5
## From how high the circle comes down, and in how many seconds.
const FALL_HEIGHT: float = 45.0
const FALL_TIME: float = 0.7

# Set by main.gd before add_child.
var map: MapData = null
var data: BuildingData = null
var camera_rig: CameraRig = null
## What the tutorial has about it, or null, and who says it.
var note: TutorialStep = null
var speaker: Speaker = null

var _middle: Vector2i = Vector2i.ONE * (BuildGrid.GRID_SIZE / 2)
var _is_falling: bool = false
var _panel: LandingPanel = null
var _ring: MeshInstance3D = null


func _ready() -> void:
	LandingPanel.look_at(
		camera_rig, Vector3(BuildGrid.GRID_SIZE, 0.0, BuildGrid.GRID_SIZE) * 0.5, OVERVIEW, true)
	_panel = LandingPanel.create("Choose where to go down", HINT, PANEL_HEIGHT, note, speaker)
	_panel.leave_requested.connect(func() -> void: leave_requested.emit())
	add_child(_panel)
	# The border of the map, because the mist is only slightly darker beyond it.
	var size := float(BuildGrid.GRID_SIZE)
	for side: int in range(4):
		var bar := BoxMesh.new()
		bar.size = Vector3(size + THICKNESS, 0.02, THICKNESS)
		var border := _add_mark(bar, BORDER_COLOR)
		border.rotation.y = side * PI * 0.5
		border.position = (
			Vector3(size * 0.5, 0.0, size * 0.5)
			+ Vector3(0.0, 0.0, size * 0.5).rotated(Vector3.UP, side * PI * 0.5))
	var ring := TorusMesh.new()
	ring.inner_radius = map.recipe.landing_radius - THICKNESS
	ring.outer_radius = map.recipe.landing_radius + THICKNESS
	ring.rings = 96
	ring.ring_segments = 4
	_ring = _add_mark(ring, COLOR)
	aim_at(_middle)


## Flat, not on the ground: hills would show in its shape.
func _add_mark(mesh: Mesh, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.disable_fog = true
	material.albedo_color = color
	material.render_priority = FogLook.PRIORITY + 1
	var mark := MeshInstance3D.new()
	mark.mesh = mesh
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)
	return mark


func _process(_delta: float) -> void:
	if not _is_falling and get_viewport().gui_get_hovered_control() == null:
		_point_at(get_viewport().get_mouse_position())


func _unhandled_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT and not _is_falling
		and _panel.takes_clicks()
	):
		_point_at(event.position)
		drop()


func _point_at(screen_pos: Vector2) -> void:
	screen_pos = TubeGlass.to_picture(screen_pos)
	var camera := camera_rig.get_camera()
	var spot: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	if spot != null:
		aim_at(BuildGrid.world_to_cell(spot))


## Hold the circle over a cell, or as close to it as all of the circle fits on the map.
func aim_at(cell: Vector2i) -> void:
	var edge := ceili(map.recipe.landing_radius)
	cell = cell.clamp(Vector2i.ONE * edge, Vector2i.ONE * (BuildGrid.GRID_SIZE - 1 - edge))
	if cell != _middle:
		_panel.problem = ""
	_middle = cell
	_ring.position = LandingZone.new(map, data, cell).center()


## Bring the circle down where it is, if there is enough open ground below it.
func drop() -> void:
	if _is_falling:
		return
	var zone := LandingZone.new(map, data, _middle)
	if zone.count_spots() < map.recipe.landing_spots:
		_panel.problem = "There is hardly any open ground down there. Try another place."
		return
	_is_falling = true
	_panel.visible = false
	LandingPanel.look_at(camera_rig, zone.center(), LandingScreen.OVERVIEW)
	_ring.position.y = FALL_HEIGHT
	var tween := create_tween()
	tween.tween_property(_ring, "position:y", 0.0, FALL_TIME).set_trans(
		Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tween.finished
	# Let it show on the ground before the rest of the map is made, which takes a moment.
	await get_tree().process_frame
	await get_tree().process_frame
	dropped.emit(_middle)
