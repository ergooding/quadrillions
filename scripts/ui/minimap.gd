## Minimap — the whole map from above, north (-Z) up. Shows buildings, deposits,
## units, enemies, the area on screen and alerts. Click or drag to move the camera.
## A right click gives an order there, and so does a click while an order waits for one.
class_name Minimap
extends Control

## Emitted while the player points at a spot, as a position on the ground.
signal location_picked(world_pos: Vector3)
## Emitted when the player gives an order there, with whether it was a right click.
signal order_given(world_pos: Vector3, is_right: bool)

## The ground is drawn in shades of the tube, so that everything on it stands out in color.
const GROUND := Color(0.13, 0.18, 0.10)
const OUTSIDE_AREA := Color(0.0, 0.0, 0.0, 0.55)
const OWN_UNIT := Color(0.75, 1.0, 0.95)
const SETTLEMENT := Color(0.42, 0.13, 0.10)
const REFRESH_INTERVAL: float = 0.1
const PING_DURATION: float = 2.5
## How far ahead the view outline reaches when the horizon is on screen.
const MAX_VIEW_DISTANCE: float = 160.0

## Set by the HUD.
var camera: Camera3D = null
var buildings_parent: Node3D = null
var horde_manager: HordeManager = null
var unit_manager: UnitManager = null
var vision: Vision = null
## Says whether an order waits for a click. Set by the HUD.
var is_order_waiting: Callable = Callable()
## The part of the window not covered by the interface, as fractions.
var view_top: float = 0.0
var view_bottom: float = 1.0

## True while the camera is being dragged along.
var _dragging: bool = false
var _image: Image = null
var _ground: Image = null
var _texture: ImageTexture = null
var _placer: BuildingPlacer = null
## Darkens where nothing can be built. Null if it has to be made again.
var _outside: ImageTexture = null
var _refresh_left: float = 0.0
## Where the camera was when the outline of the screen was drawn.
var _shown_view: Transform3D = Transform3D()
var _pings: Array[Dictionary] = []   # {pos: Vector2 in cells, age: float}


func _init() -> void:
	clip_contents = true
	texture_filter = UiArt.FILTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	_image = Image.create(BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE, false, Image.FORMAT_RGB8)
	_texture = ImageTexture.create_from_image(_image)
	Terrain.cleared.connect(func(cells: Array[Vector2i]) -> void:
		if _ground != null:
			for cell: Vector2i in cells:
				_paint_cell(cell))


## Show the building area while the player is placing something.
func follow_placing(placer: BuildingPlacer) -> void:
	_placer = placer
	_placer.build_area.changed.connect(func() -> void: _outside = null)


## Flash a spot, such as where an attack is happening.
func ping(world_pos: Vector3) -> void:
	_pings.append({"pos": Vector2(world_pos.x, world_pos.z), "age": 0.0})


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		_dragging = false
		if not button.pressed:
			return
		if button.button_index == MOUSE_BUTTON_RIGHT:
			order_given.emit(_spot_at(button.position), true)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if is_order_waiting.is_valid() and is_order_waiting.call():
				order_given.emit(_spot_at(button.position), false)
			else:
				_dragging = true
				location_picked.emit(_spot_at(button.position))
	elif event is InputEventMouseMotion and _dragging:
		location_picked.emit(_spot_at((event as InputEventMouseMotion).position))


func _spot_at(at: Vector2) -> Vector3:
	var cell := (at / size).clamp(Vector2.ZERO, Vector2.ONE) * BuildGrid.GRID_SIZE
	return Vector3(cell.x, 0.0, cell.y)


func _process(delta: float) -> void:
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = REFRESH_INTERVAL
		_refresh_image()
	for ping_data: Dictionary in _pings:
		ping_data.age += delta
	var had_pings := not _pings.is_empty()
	_pings = _pings.filter(func(p: Dictionary) -> bool: return p.age < PING_DURATION)
	# In between, only what moves.
	var view := camera.global_transform if camera != null else Transform3D()
	if had_pings or view != _shown_view or _refresh_left == REFRESH_INTERVAL:
		_shown_view = view
		queue_redraw()


func _refresh_image() -> void:
	if _ground == null:
		_paint_ground()
	_image.copy_from(_ground)
	if buildings_parent != null:
		for node: Node in buildings_parent.get_children():
			if not node.has_meta("building_data"):
				continue   # the placement ghost
			_image.fill_rect(BuildGrid.footprint_at(
				(node as Node3D).position, BuildGrid.size_of(node)),
				UiArt.GREEN.darkened(0.5) if BuildGrid.is_lowered(node) else UiArt.GREEN)
	var bounds := Rect2i(Vector2i.ZERO, _image.get_size())
	if unit_manager != null:
		for unit: PlayerUnit in unit_manager.units:
			for spot: Vector3 in unit.bodies():
				var cell := BuildGrid.world_to_cell(spot)
				if bounds.has_point(cell):
					_image.set_pixelv(cell, OWN_UNIT)
	if horde_manager != null:
		for building: NativeBuilding in horde_manager.native_buildings.standing:
			if building.is_seen:
				_image.set_pixelv(BuildGrid.world_to_cell(building.position), UiArt.YELLOW)
		for unit: HordeUnit in horde_manager.units:
			if not unit.is_seen:
				continue
			var cell := BuildGrid.world_to_cell(unit.position)
			if bounds.has_point(cell):
				_image.set_pixelv(cell, UiArt.RED)
	_texture.update(_image)


## The parts that rarely change: terrain, deposits and where enemies come from.
func _paint_ground() -> void:
	_ground = Image.create(BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE, false, Image.FORMAT_RGB8)
	_ground.fill(GROUND)
	if horde_manager == null:
		return
	# The same as _paint_cell for each, but much quicker.
	var map := horde_manager.map
	var top := (map.recipe.levels - 1) * map.recipe.level_height
	var pixels := PackedByteArray()
	pixels.resize(BuildGrid.GRID_SIZE * BuildGrid.GRID_SIZE * 3)
	var i := 0
	for y: int in range(BuildGrid.GRID_SIZE):
		for x: int in range(BuildGrid.GRID_SIZE):
			var thing := map.scenery_types[map.scenery[i]]
			var color := thing.color if thing != null else _ground_color(
				map.types[map.kinds[i]].color, map.heights[i + y] / top)
			pixels[i * 3] = color.r8
			pixels[i * 3 + 1] = color.g8
			pixels[i * 3 + 2] = color.b8
			i += 1
	_ground.set_data(
		BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE, false, Image.FORMAT_RGB8, pixels)
	for settlement: Settlement in map.settlements:
		for cell: Vector2i in settlement.cover:
			_paint_cell(cell)
		if settlement.is_revealed and not settlement.is_destroyed:
			_ground.fill_rect(Rect2i(settlement.area), SETTLEMENT)


## What stands on a cell, or else the ground.
func _paint_cell(cell: Vector2i) -> void:
	var map := horde_manager.map
	if map.is_known_settled(cell):
		_ground.set_pixelv(cell, SETTLEMENT)
		return
	var thing := map.shown_scenery_at(cell)
	if thing != null:
		_ground.set_pixelv(cell, thing.color)
		return
	var tint := map.type_at(cell).color
	var top := (map.recipe.levels - 1) * map.recipe.level_height
	_ground.set_pixelv(
		cell, _ground_color(tint, map.heights[cell.y * (BuildGrid.GRID_SIZE + 1) + cell.x] / top))


## Higher ground is lighter. height is from 0 to 1.
static func _ground_color(tint: Color, height: float) -> Color:
	var color := (GROUND * lerpf(0.75, 1.7, height)).lerp(Color(tint, 1.0), tint.a)
	return UiArt.SCREEN.lerp(UiArt.INK, clampf(color.get_luminance() * 1.1, 0.0, 0.6))


func _paint_outside() -> ImageTexture:
	var image := Image.create(BuildGrid.GRID_SIZE, BuildGrid.GRID_SIZE, false, Image.FORMAT_RGBA8)
	for y: int in range(BuildGrid.GRID_SIZE):
		for x: int in range(BuildGrid.GRID_SIZE):
			if not _placer.build_area.has_cell(Vector2i(x, y)):
				image.set_pixel(x, y, OUTSIDE_AREA)
	return ImageTexture.create_from_image(image)


func _draw() -> void:
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, size), false)
	if vision != null and vision.enabled:
		draw_texture_rect(vision.texture, Rect2(Vector2.ZERO, size), false)
	if _placer != null and _placer.is_placing():
		if _outside == null:
			_outside = _paint_outside()
		draw_texture_rect(_outside, Rect2(Vector2.ZERO, size), false)
	var cell_size := size.x / BuildGrid.GRID_SIZE

	for ping_data: Dictionary in _pings:
		var beat := fmod(ping_data.age, 0.8) / 0.8
		var half := lerpf(12.0, 2.0, beat) * cell_size
		var at: Vector2 = ping_data.pos * cell_size
		draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), UiArt.RED, false, 2.0)

	if camera == null:
		return
	var outline := PackedVector2Array()
	for corner: Vector2 in [
		Vector2(0.0, view_top), Vector2(1.0, view_top),
		Vector2(1.0, view_bottom), Vector2(0.0, view_bottom),
	]:
		outline.append(_ground_under(corner) * cell_size)
	outline.append(outline[0])
	draw_polyline(outline, UiArt.TEXT, 2.0)


## Where a point on screen, given as fractions of the window, meets the ground.
func _ground_under(fraction: Vector2) -> Vector2:
	var screen_pos := fraction * camera.get_viewport().get_visible_rect().size
	var origin := camera.project_ray_origin(screen_pos)
	origin.y -= (camera.get_parent() as Node3D).position.y   # the ground there
	var direction := camera.project_ray_normal(screen_pos)
	var flat := Vector2(direction.x, direction.z)
	var distance := MAX_VIEW_DISTANCE
	if direction.y < 0.0:
		distance = minf(distance, flat.length() * origin.y / -direction.y)
	return Vector2(origin.x, origin.z) + flat.normalized() * distance
