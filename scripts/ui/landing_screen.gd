## LandingScreen — the start of a run: the player looks over the map and clicks where the Town
## Hall should land. Shows what the building area would have there. main.gd makes the rest of
## the game once it has landed. LandingZone has the rules.
class_name LandingScreen
extends Node3D

## Emitted when the Town Hall has touched down, with the cell in its middle.
signal landed(cell: Vector2i)
## The player doesn't want to play this map.
signal leave_requested

const PANEL_SIZE := Vector2(490.0, 440.0)
## How far away the camera is while the player chooses, and when it comes down.
const OVERVIEW: float = 74.0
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

var _cell: Vector2i = Vector2i(-1, -1)
var _problem: String = ""
var _is_descending: bool = false

var _layer: CanvasLayer = null
var _survey_label: Label = null
var _message_label: Label = null
var _ghost: BuildingLook = null
var _outline_open: Node3D = null
var _outline_closed: Node3D = null
var _zone_outline: MeshInstance3D = null
var _area: ImageTexture = null


func _ready() -> void:
	camera_rig.zoom_to(OVERVIEW, true)
	_area = ImageTexture.create_from_image(
		Image.create(BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE, false, Image.FORMAT_R8))
	ground_material.set_shader_parameter("build_area", _area)
	ground_material.set_shader_parameter("planning", 1.0)
	ground_material.set_shader_parameter("placing", DIMMING)

	_ghost = BuildingLook.create(zone.data)
	add_child(_ghost)
	_outline_open = Selection.make_outline(zone.data.footprint, Selection.OWN_COLOR)
	_outline_closed = Selection.make_outline(zone.data.footprint, Selection.ENEMY_COLOR)
	add_child(_outline_open)
	add_child(_outline_closed)
	_zone_outline = _make_zone_outline()
	add_child(_zone_outline)
	_build_panel()
	aim_at(BuildGrid.world_to_cell(camera_rig.position))


func _build_panel() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	var panel := FramedPanel.new()
	panel.position = Vector2(14.0, 14.0)
	panel.size = PANEL_SIZE
	panel.screens = [Rect2(10.0, 10.0, -10.0, -10.0)]
	_layer.add_child(panel)
	_add_label(panel, "Choose where to land", UiArt.GOLD, 18.0)
	_add_label(
		panel, note.detail if note != null
		else "Click in the yellow zone. The bright\nground is where you can build then.",
		UiArt.GOLD if note != null else UiArt.TEXT_DIM, 42.0)
	_survey_label = _add_label(panel, "", UiArt.TEXT, 94.0)
	_survey_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_survey_label.size.x = PANEL_SIZE.x - 40.0
	var button := ConsoleButton.new()
	button.text = "Back to the sector" if GameRun.setup.is_expedition else "Main menu"
	button.position = Vector2(18.0, PANEL_SIZE.y - 46.0)
	button.size = Vector2(PANEL_SIZE.x - 36.0, 28.0)
	button.pressed.connect(func() -> void: leave_requested.emit())
	panel.add_child(button)

	if note != null:
		var comms := CommsPanel.new()
		_layer.add_child(comms)
		comms.position = Vector2(PANEL_SIZE.x + 28.0, 14.0)
		comms.say(speaker, note.lines)

	_message_label = UiArt.label("", UiArt.RED)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_message_label.offset_top = -60.0
	_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_message_label)


func _add_label(panel: Control, text: String, color: Color, y: float) -> Label:
	var label := UiArt.label(text, color)
	label.position = Vector2(20.0, y)
	panel.add_child(label)
	return label


func _process(_delta: float) -> void:
	if _is_descending or get_viewport().gui_get_hovered_control() != null:
		return
	var camera := camera_rig.get_camera()
	var at := get_viewport().get_mouse_position()
	var spot: Variant = Terrain.pick(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if spot != null:
		aim_at(BuildGrid.world_to_cell(spot))


func _unhandled_input(event: InputEvent) -> void:
	if (
		event is InputEventMouseButton and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT and not _is_descending
	):
		land()


## Look at landing with the middle on a cell.
func aim_at(cell: Vector2i) -> void:
	cell = cell.clamp(Vector2i.ZERO, Vector2i.ONE * (BuildGrid.GRID_SIZE - 1))
	if cell == _cell:
		return
	_cell = cell
	_problem = zone.problem(cell)
	var center := zone.center_at(cell)
	var footprint := zone.footprint_at(cell)
	var planned: Array[Rect2i] = []
	if _problem == "":
		planned.append(footprint)
	Terrain.show_planned(planned)
	_ghost.visible = _problem == ""
	if _ghost.visible:
		_ghost.position = center + Vector3(0.0, Terrain.plane_height(footprint), 0.0)
	_outline_open.visible = _problem == ""
	_outline_closed.visible = _problem != ""
	_outline_open.position = center
	_outline_closed.position = center
	_message_label.text = _problem
	_show_area(center)
	_show_survey(cell)


## Bring the Town Hall down where it is aimed at, if it can land there.
func land() -> void:
	if _problem != "" or _is_descending:
		return
	_is_descending = true
	_layer.visible = false
	_zone_outline.visible = false
	_outline_open.visible = false
	_ghost.visible = false
	ground_material.set_shader_parameter("planning", 0.0)
	ground_material.set_shader_parameter("placing", 0.0)
	var center := zone.center_at(_cell)
	camera_rig.go_to(center)
	camera_rig.zoom_to(CLOSE_UP)
	var floor_height := Terrain.plane_height(zone.footprint_at(_cell))
	await Descent.start(self, zone.data, center, floor_height).landed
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
	_survey_label.text = "\n".join(lines)


## A line around the zone, along the edges of its cells.
func _make_zone_outline() -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var reach := ceili(Terrain.map.recipe.landing_radius) + 1
	var middle := Vector2i.ONE * (BuildGrid.GRID_SIZE / 2)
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
	result.material_override = Terrain.marker_material(ZONE_COLOR)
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
