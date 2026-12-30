## DepositLabels — tells the player how much stone and timber is left. Pointing at a deposit shows
## what is in that cell and in all of it. While Alt is held, or while gatherers or their building
## are selected or being placed, every deposit in view shows its amount, and so does every
## building with gatherers for what is left around it. Nothing shows for land that wasn't
## explored. What units can take from a find shows in the same way, and while somebody takes it,
## how long that still takes. Created by main.gd.
class_name DepositLabels
extends CanvasLayer

## Deposits with less than this many cells only show when they are pointed at.
const LEAST_CELLS: int = 4
const LINE: float = 18.0
const TIMBER := Color(0.95, 0.74, 0.42)
const STONE := Color(0.82, 0.87, 0.95)
const FIND := Color(1.0, 0.86, 0.35)

# Injected by main.gd before add_child.
var camera: Camera3D = null
var gathering: Gathering = null
var selection: Selection = null
var placer: BuildingPlacer = null
var vision: Vision = null
var finds: Finds = null

var _canvas: Control = null


func _ready() -> void:
	layer = 0   # below the interface
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_labels)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _draw_labels() -> void:
	var is_all := Input.is_key_pressed(KEY_ALT)
	var wanted := "" if is_all else _resource_in_hand()
	if is_all or wanted != "":
		for deposit: Deposit in Terrain.map.deposits:
			if (
				deposit.amount > 0 and deposit.cells.size() >= LEAST_CELLS
				and (is_all or deposit.resource == wanted)
				and vision.has_explored(deposit.middle)
			):
				_draw_at(
					Terrain.lift(BuildGrid.cell_to_world_center(deposit.middle, Vector2i.ONE))
					+ Vector3.UP * 1.2,
					[_with_commas(deposit.amount)], _color_of(deposit.resource))
		for node: Node3D in gathering.nodes():
			var resource := ExtractAbility.of(node.get_meta("building_data")).resource
			if is_all or resource == wanted:
				_draw_at(
					Terrain.lift(node.position) + Vector3.UP * 2.4,
					["%s left nearby" % _with_commas(gathering.left_near(node))], _color_of(resource))
	for cell: Vector2i in finds.cells():
		var left := finds.time_left(cell)
		if left >= 0.0 or (is_all and vision.has_explored(cell)):
			_draw_find(cell, left)
	_draw_pointed_at()


func _draw_find(cell: Vector2i, left: float) -> void:
	var thing := Terrain.map.scenery_at(cell)
	_draw_at(
		Terrain.lift(BuildGrid.cell_to_world_center(cell, Vector2i.ONE)) + Vector3.UP * 3.0,
		["Taking it: %ds" % ceili(left) if left >= 0.0
			else Economy.describe(FindAbility.of(thing).yields)], FIND)



## What the selected or planned things gather, or "".
func _resource_in_hand() -> String:
	if placer.is_placing():
		var extract := ExtractAbility.of(placer.get_active_data())
		return extract.resource if extract != null else ""
	if selection.building != null:
		var extract := ExtractAbility.of(selection.building.get_meta("building_data"))
		return extract.resource if extract != null else ""
	if selection.own_unit != null:
		var gather := GatherAbility.of(selection.own_unit.data)
		return gather.resource if gather != null else ""
	return ""


func _draw_pointed_at() -> void:
	if get_viewport().gui_get_hovered_control() != null:
		return
	var mouse := _canvas.get_local_mouse_position()
	var aim := TubeGlass.to_picture(mouse)
	var at: Variant = Terrain.pick(
		camera.project_ray_origin(aim), camera.project_ray_normal(aim))
	if at == null:
		return
	var cell := BuildGrid.world_to_cell(at)
	var map := Terrain.map
	if cell in finds.cells() and vision.has_explored(cell):
		var thing := map.scenery_at(cell)
		_draw_lines(mouse + Vector2(0.0, -LINE * 2.6), [
			"%s: %s" % [thing.display_name, Economy.describe(FindAbility.of(thing).yields)],
			"Send a unit to take it",
		], FIND)
		return
	var deposit := map.deposit_at(cell)
	if deposit == null or BuildGrid.is_occupied(cell) or not vision.has_explored(cell):
		return
	var what := Economy.display_name(deposit.resource).to_lower()
	_draw_lines(mouse + Vector2(0.0, -LINE * 2.6), [
		"%s: %d of %d %s" % [
			map.scenery_at(cell).display_name, map.amount_at(cell),
			DepositAbility.of(map.scenery_at(cell)).amount, what],
		"All of it: %s %s" % [_with_commas(deposit.amount), what],
	], _color_of(deposit.resource))


static func _color_of(resource: String) -> Color:
	return STONE if resource == Economy.STONE else TIMBER


func _draw_at(at: Vector3, lines: Array, color: Color) -> void:
	if camera.is_position_in_frustum(at):
		_draw_lines(TubeGlass.to_screen(camera.unproject_position(at)), lines, color)


## Lines of text on a dark plate, around a spot on the screen.
func _draw_lines(middle: Vector2, lines: Array, color: Color) -> void:
	var width := 0.0
	for line: String in lines:
		width = maxf(width, UiArt.text_width(line))
	var area := Rect2(
		(middle - Vector2(width * 0.5 + 6.0, 0.0)).floor(), Vector2(width + 12.0, lines.size() * LINE + 4.0))
	_canvas.draw_rect(area, Color(UiArt.SCREEN, 0.82))
	for i: int in range(lines.size()):
		UiArt.draw_text(
			_canvas, lines[i], area.position + Vector2(6.0, LINE * (i + 1) - 2.0), color)


static func _with_commas(amount: int) -> String:
	var result := str(amount)
	for at: int in range(result.length() - 3, 0, -3):
		result = result.insert(at, ",")
	return result
