## LandingScreen — the second step of a run, after CircleScreen: the player sees the land in the
## circle and places the Town Hall there. It comes down where the button goes down. Dragging
## before letting go turns its front to the cursor, as when placing any building. Shows what the
## building area would have there. main.gd makes the rest of the game once it has landed.
## LandingZone has the rules.
class_name LandingScreen
extends Node3D

## Emitted when the Town Hall has touched down, with the cell in its middle. facing says where
## its front looks.
signal landed(cell: Vector2i)
## The player doesn't want to play this map.
signal leave_requested

const PANEL_HEIGHT: float = 470.0
const HINT := (
	"Click inside the circle to land it. To choose where its front looks, hold the button and drag,"
	+ " or press [Q] and [E].")
## How far away the camera is while the player chooses, and when it comes down.
const OVERVIEW: float = 50.0
const CLOSE_UP: float = 26.0
## How much the ground outside the building area is dimmed. Less than when placing a building,
## because the player is comparing places all over the map.
const DIMMING: float = 0.5
const ZONE_COLOR := Color(1.0, 0.78, 0.25)
const ZONE_WIDTH: float = 0.3

# Set by main.gd before add_child.
var zone: LandingZone = null
var camera_rig: CameraRig = null
var ground_material: ShaderMaterial = null
## What the tutorial has about landing, or null, and who says it.
var note: TutorialStep = null
var speaker: Speaker = null

## Which way the front looks, see BuildingData.AHEAD.
var facing: int = 0

var _cell: Vector2i = Vector2i(-1, -1)
## While the button is down: the building stays, and its front follows the cursor.
var _is_held: bool = false
var _held_facing: int = 0
var _problem: String = ""
var _is_descending: bool = false

var _panel: LandingPanel = null
var _ghost: BuildingLook = null
var _front: FrontMark = null
var _outline_open: Node3D = null
var _outline_closed: Node3D = null
var _zone_outline: MeshInstance3D = null
var _area: ImageTexture = null


func _ready() -> void:
	LandingPanel.look_at(camera_rig, zone.center(), OVERVIEW)
	camera_rig.right_clicked.connect(func(_at: Vector2) -> void: _let_go())
	_area = ImageTexture.create_from_image(
		Image.create(BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE, false, Image.FORMAT_R8))
	ground_material.set_shader_parameter("build_area", _area)
	ground_material.set_shader_parameter("planning", 1.0)
	ground_material.set_shader_parameter("placing", DIMMING)

	_make_ghost()
	_outline_open = Selection.make_outline(zone.data.footprint, Selection.OWN_COLOR)
	_outline_closed = Selection.make_outline(zone.data.footprint, Selection.ENEMY_COLOR)
	add_child(_outline_open)
	add_child(_outline_closed)
	_zone_outline = _make_zone_outline()
	add_child(_zone_outline)
	_panel = LandingPanel.create("Place the Town Hall", HINT, PANEL_HEIGHT, note, speaker)
	_panel.leave_requested.connect(func() -> void: leave_requested.emit())
	add_child(_panel)
	aim_at(zone.middle)


## The Town Hall as it would stand, with a mark at its front.
func _make_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_front.queue_free()
	_ghost = BuildingLook.create(zone.data, facing)
	add_child(_ghost)
	_front = FrontMark.new(zone.data, facing)
	add_child(_front)


func _process(_delta: float) -> void:
	if not _is_descending and (_is_held or get_viewport().gui_get_hovered_control() == null):
		_point_at(get_viewport().get_mouse_position())


func _point_at(screen_pos: Vector2) -> void:
	screen_pos = TubeGlass.to_picture(screen_pos)
	var camera := camera_rig.get_camera()
	var spot: Variant = Terrain.pick(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))
	if spot == null:
		return
	if _is_held:
		var way: Vector3 = spot - zone.center_at(_cell)
		var is_dragged := way.length() >= _turn_distance()
		turn_to(BuildingData.facing_towards(way) if is_dragged else _held_facing)
	else:
		aim_at(BuildGrid.world_to_cell(spot))


## The cursor has to leave the building before its front follows.
func _turn_distance() -> float:
	return (zone.data.footprint.x * 0.5 + BuildingPlacer.TURN_DISTANCE) * BuildGrid.CELL_SIZE


# The end of a drag is read here, because _unhandled_input never hears of it when the button is
# let go over a panel.
func _input(event: InputEvent) -> void:
	if (
		_is_held and event is InputEventMouseButton and not event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		_point_at(event.position)
		_is_held = false
		land()


func _unhandled_input(event: InputEvent) -> void:
	if _is_descending or not event.is_pressed():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not _panel.takes_clicks():
			return
		_point_at(event.position)
		if _problem == "":
			_is_held = true
			_held_facing = facing
	elif event is InputEventKey and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_let_go()
			KEY_Q:
				_turn_by(-1)
			KEY_E:
				_turn_by(1)


func _turn_by(quarters: int) -> void:
	turn_to(posmod(facing + quarters, 4))
	_held_facing = facing


## Give up the spot where the button went down.
func _let_go() -> void:
	if _is_held:
		_is_held = false
		turn_to(_held_facing)


## Turn the front of the Town Hall.
func turn_to(new_facing: int) -> void:
	if new_facing == facing:
		return
	facing = new_facing
	_make_ghost()
	_place_ghost()


## Look at landing with the middle on a cell.
func aim_at(cell: Vector2i) -> void:
	cell = cell.clamp(Vector2i.ZERO, Vector2i.ONE * (BuildGrid.GRID_SIZE - 1))
	if cell == _cell:
		return
	_cell = cell
	_problem = zone.problem(cell)
	var center := zone.center_at(cell)
	var planned: Array[Rect2i] = []
	if _problem == "":
		planned.append(zone.footprint_at(cell))
	Terrain.show_planned(planned)
	_place_ghost()
	_outline_open.visible = _problem == ""
	_outline_closed.visible = _problem != ""
	_outline_open.position = center
	_outline_closed.position = center
	_panel.problem = _problem
	_show_area(center)
	_show_survey(cell)


func _place_ghost() -> void:
	var center := zone.center_at(_cell)
	_ghost.visible = _problem == ""
	_front.visible = _ghost.visible
	_front.position = center
	if _ghost.visible:
		_ghost.position = center + Vector3(0.0, Terrain.plane_height(zone.footprint_at(_cell)), 0.0)


## Bring the Town Hall down where it is aimed at, if it can land there.
func land() -> void:
	if _problem != "" or _is_descending:
		return
	_is_descending = true
	_panel.visible = false
	_front.visible = false
	_zone_outline.visible = false
	_outline_open.visible = false
	_ghost.visible = false
	ground_material.set_shader_parameter("planning", 0.0)
	ground_material.set_shader_parameter("placing", 0.0)
	var center := zone.center_at(_cell)
	camera_rig.go_to(center)
	camera_rig.zoom_to(CLOSE_UP)
	var floor_height := Terrain.plane_height(zone.footprint_at(_cell))
	await Descent.start(self, zone.data, facing, center, floor_height).landed
	landed.emit(_cell)


## Let the ground's shader show the building area as it does later on; see BuildAreaPreview.
func _show_area(center: Vector3) -> void:
	var size := BuildGrid.GRID_SIZE
	var pixels := PackedByteArray()
	pixels.resize(size * size)
	for cell: Vector2i in BuildArea.territory_of(zone.data, center):
		pixels[cell.y * size + cell.x] = BuildAreaPreview.INSIDE
	_area.update(Image.create_from_data(size, size, false, Image.FORMAT_R8, pixels))


func _show_survey(cell: Vector2i) -> void:
	var survey := zone.survey(cell)
	var lines := PackedStringArray()
	for resource: String in survey.deposits:
		var count: int = survey.deposits[resource]
		lines.append("%s: %s" % [
			Economy.display_name(resource), str(count) if count > 0 else "none"
		])
	lines.append("Room to build: %d cells" % survey.room)
	lines.append("Locals: %s" % Terrain.map.civilization.display_name)
	lines.append(
		"Nearest locals: %d cells away" % survey.natives if survey.natives >= 0
		else "Nearest locals: unknown")
	lines.append("")
	lines.append(Terrain.map.civilization.tactics)
	lines.append("What helps: %s" % Terrain.map.civilization.answer)
	_panel.facts = "\n".join(lines)


## A line around the zone, along the edges of its cells.
func _make_zone_outline() -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var reach := ceili(Terrain.map.recipe.landing_radius) + 1
	var middle := zone.middle
	for x: int in range(middle.x - reach, middle.x + reach + 1):
		for y: int in range(middle.y - reach, middle.y + reach + 1):
			var cell := Vector2i(x, y)
			if not zone.has_cell(cell):
				continue
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not zone.has_cell(cell + side):
					_add_edge(vertices, Vector2(cell) + Vector2.ONE * 0.5 + Vector2(side) * 0.5, side)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	if not vertices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var result := MeshInstance3D.new()
	result.mesh = mesh
	result.material_override = Terrain.marker_material(ZONE_COLOR, true)
	result.extra_cull_margin = 20.0
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.position.y = Selection.MARKER_HEIGHT
	return result


## A bar across the middle of a cell's side, which faces out.
static func _add_edge(vertices: PackedVector3Array, at: Vector2, out: Vector2i) -> void:
	var across := Vector2(out) * ZONE_WIDTH * 0.5
	var along := Vector2(out).orthogonal() * (0.5 + ZONE_WIDTH * 0.5)
	for corner: Vector2 in [
		at - along - across, at - along + across, at + along + across,
		at - along - across, at + along + across, at + along - across,
	]:
		vertices.append(Vector3(corner.x, 0.0, corner.y))
