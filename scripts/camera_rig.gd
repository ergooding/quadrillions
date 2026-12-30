## CameraRig — RTS camera that goes from an overhead view down to eye level.
## The rig is a pivot that follows the height of the ground; the Camera3D child orbits around it.
## The mouse wheel zooms towards the cursor, and dragging with the middle button rotates and
## tilts. With Ctrl held, that drag pulls the ground along instead, and so does one with the
## right button. The rest works like in Warcraft 3:
## the arrow keys and the edges of the window pan, Insert and Delete rotate, and Page Up and
## Page Down zoom. On top of that, Home and End tilt.
##
## Zooming in also lowers the camera, so scrolling alone ends among the units.
## Tilting adds to that automatic angle.
class_name CameraRig
extends Node3D

## The right button was let go without dragging, with where it was pressed. Anything a right click should do must listen to this, not to the button.
signal right_clicked(screen_pos: Vector2)

## Pan speed in world units/second. Slower close to the ground and faster from high up.
@export var pan_speed: float = 20.0
## Rotation speed of the keys in degrees/second.
@export var rotate_speed: float = 90.0
## Tilt speed of the keys in degrees/second.
@export var tilt_speed: float = 60.0
## Degrees turned per pixel of middle-mouse drag.
@export var drag_sensitivity: float = 0.3
## Each wheel step multiplies the distance by this (or divides, going out).
@export var zoom_factor: float = 0.85
## Wheel steps per second while a zoom key is held.
@export var key_zoom_speed: float = 9.0
## How close to the edge of the window the cursor pans, in interface units.
@export var edge_width: float = 6.0
## Closest and farthest distance from the pivot. The farthest shows the whole map from above
## the clouds; see Weather.CLOUDS_FROM.
@export var zoom_min: float = 3.0
@export var zoom_max: float = 230.0
## From this distance outwards the view uses overhead_pitch.
@export var overhead_distance: float = 22.0
## Angle below the horizon, in degrees, when far away and when fully zoomed in.
@export var overhead_pitch: float = 55.0
@export var ground_pitch: float = 8.0
## Limits for the final angle, including manual tilt.
@export var pitch_min: float = 4.0
@export var pitch_max: float = 85.0
## How quickly the camera catches up with input. Higher is snappier.
@export var smoothing: float = 14.0

## Height above the ground the camera aims at when fully zoomed in.
const EYE_HEIGHT: float = 1.0
## Space kept between the camera and the ground or a roof below it.
const CLEARANCE: float = 0.4
## Pan speed stays between these shares of pan_speed.
const MIN_PAN_SCALE: float = 0.25
const MAX_PAN_SCALE: float = 2.5
## An explosion shakes the view by at most this share of its distance, and that is over in
## about so many seconds.
const MOST_SHAKE: float = 0.02
const SHAKE_TIME: float = 0.35
const SHAKE_SPEED: float = 70.0
## How quickly the view follows the height of the ground below it.
const HEIGHT_SMOOTHING: float = 5.0
## A right click becomes a drag once the cursor has moved this far, in interface units, and the
## button was held for so many milliseconds. A quick click may slip further, so that it isn't
## lost as an order.
const CLICK_SLOP: float = 6.0
const CLICK_TIME: int = 180
const QUICK_CLICK_SLOP: float = 24.0
## Below this angle under the horizon, in radians, the ground is too far away to
## follow the cursor exactly. See _drag_point().
const SHALLOW_ANGLE: float = 0.26

## What a saved game has of it, to look at the same spot again.
const SAVED: Array[StringName] = [
	&"_target_position", &"_target_yaw", &"_target_distance", &"_target_tilt",
]

## Area the pivot may move in, on X and Z. Set by main.gd before add_child.
var bounds: Rect2 = Rect2()
## How far above the window's middle the pivot appears, as a share of half the
## window height. Centers the view in the part the interface leaves open.
var view_shift: float = 0.0

# The Camera3D child. Set in _ready().
var _camera: Camera3D = null

# Where input wants the camera to be.
var _target_position: Vector3 = Vector3.ZERO
var _target_yaw: float = 0.0
var _target_distance: float = 22.0
var _target_tilt: float = 0.0   # degrees added to the automatic pitch

# Smoothed values actually shown.
var _distance: float = 22.0
var _tilt: float = 0.0
var _shown_position: Vector3 = Vector3.ZERO   # in the frame before; drags move it in between
var _pivot_roof: float = 0.0    # height of the ground or building under the pivot
var _camera_roof: float = 0.0   # the same under the camera
var _ground: float = 0.0        # height of the ground under the pivot

var _sway := CameraSway.new()
var _shake: float = 0.0         # how hard it shakes now, from 0 to 1

var _dragging: bool = false       # middle button went down on the map
var _pulling: bool = false        # with Ctrl: pulls the ground along instead of looking around
var _drag_from: Vector2 = Vector2.ZERO
var _cursor_inside: bool = false  # the cursor is in the window, and has moved there
var _right_held: bool = false     # right button went down on the map
var _panning: bool = false        # and has moved far enough to be a drag
var _pan_from: Vector2 = Vector2.ZERO   # cursor position panned up to so far
var _right_since: int = 0         # when the right button went down


func _ready() -> void:
	_target_position = position
	_target_yaw = rotation.y
	_camera = Camera3D.new()
	add_child(_camera)
	_ground = Terrain.height_at(position)
	position.y = _ground
	_shown_position = position
	_pivot_roof = _roof_height(global_position)
	_camera_roof = _ground
	_place_camera(1.0)


## Returns the Camera3D node for raycasting in BuildingPlacer.
func get_camera() -> Camera3D:
	return _camera


## How far the camera is from the spot it looks at, without the way it is lifted over things.
func distance() -> float:
	return _distance


## A part of the map that has everything on screen in it, up to a height above the ground, and as
## far around that as asked for. It is only a rectangle, so there is more in it than shows.
func area_in_view(height: float, margin: float) -> Rect2:
	var result := Rect2()
	var top := Terrain.highest() + height
	var screen := _camera.get_viewport().get_visible_rect().size
	for i: int in range(4):
		var corner := screen * Vector2(i % 2, i / 2)
		var from := _camera.project_ray_origin(corner)
		var way := _camera.project_ray_normal(corner)
		var near := 0.0
		var far := _camera.far
		if way.y < 0.0:
			near = maxf(from.y - top, 0.0) / -way.y
			far = minf(maxf(from.y, 0.0) / -way.y, far)
		for distance: float in [near, far]:
			var at := from + way * distance
			var spot := Rect2(at.x, at.z, 0.0, 0.0)
			result = spot if i == 0 and distance == near else result.merge(spot)
	return result.grow(margin)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cursor_inside = false


func _process(delta: float) -> void:
	if not HandbookWindow.is_open():
		_handle_pan(delta)
		_handle_rotate(delta)
		_handle_zoom(delta)

	var before := _shown_position
	var yaw_before := rotation.y
	var distance_before := _distance
	var weight := 1.0 - exp(-smoothing * delta)
	_ground = lerpf(_ground, Terrain.height_at(position), 1.0 - exp(-HEIGHT_SMOOTHING * delta))
	position = position.lerp(_target_position, weight)
	position.y = _ground
	rotation.y = lerpf(rotation.y, _target_yaw, weight)
	_distance = lerpf(_distance, _target_distance, weight)
	_tilt = lerpf(_tilt, _target_tilt, weight)
	_place_camera(weight)
	_shown_position = position
	_sway.advance(delta, CameraSway.movement(
		position - before, rotation.y, rotation.y - yaw_before, log(_distance / distance_before),
		_distance, delta), _is_pulling_ground(),
		Settings.amount(&"camera_sway") if Settings.is_on(&"feed_on") else 0.0)
	var swayed := _sway.apply(_camera, _distance)
	_shake = maxf(_shake - delta / SHAKE_TIME, 0.0)
	var swing := _shake * _shake * MOST_SHAKE * _distance
	var time := Time.get_ticks_msec() * 0.001 * SHAKE_SPEED
	_camera.h_offset = swayed.x + sin(time) * swing
	_camera.v_offset = swayed.y + sin(time * 1.3 + 1.0) * swing


## Whether the player holds on to a spot on the ground. _panning alone doesn't say, because it
## stays as it was until the next time the button goes down.
func _is_pulling_ground() -> bool:
	return _right_held and _panning or _dragging and _pulling


# Drag movement is read here rather than in _unhandled_input so that a drag
# keeps going, and can end, while the cursor is over a HUD button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_cursor_inside = true
		# A button missing from the mask was released outside the window.
		_dragging = _dragging and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE != 0
		_right_held = _right_held and motion.button_mask & MOUSE_BUTTON_MASK_RIGHT != 0
		if _dragging and _pulling:
			_drag_ground(_drag_from, motion.position)
			_drag_from = motion.position
		elif _dragging:
			_target_yaw -= deg_to_rad(motion.relative.x * drag_sensitivity)
			_add_tilt(motion.relative.y * drag_sensitivity)
		if _right_held:
			var is_quick := Time.get_ticks_msec() - _right_since < CLICK_TIME
			_panning = _panning or motion.position.distance_to(_pan_from) > (
				QUICK_CLICK_SLOP if is_quick else CLICK_SLOP)
			if _panning:
				_drag_ground(_pan_from, motion.position)
				_pan_from = motion.position
	elif event is InputEventMouseButton and not event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and _right_held:
			_right_held = false
			if not _panning:
				right_clicked.emit(_pan_from)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_in(mb.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				_target_distance = minf(_target_distance / zoom_factor, zoom_max)
			MOUSE_BUTTON_MIDDLE:
				_dragging = true
				_pulling = mb.is_command_or_control_pressed()
				_drag_from = mb.position
			MOUSE_BUTTON_RIGHT:
				_right_held = true
				_panning = false
				_pan_from = mb.position
				_right_since = Time.get_ticks_msec()


func _handle_pan(delta: float) -> void:
	var dir := Input.get_vector(
		"camera_pan_left", "camera_pan_right", "camera_pan_up", "camera_pan_down"
	)
	dir = (dir + _edge_direction()).limit_length()
	if dir == Vector2.ZERO:
		return
	# Pan relative to where the camera faces.
	var speed := pan_speed * Settings.amount(&"pan_speed") * clampf(_distance / overhead_distance, MIN_PAN_SCALE, MAX_PAN_SCALE)
	var move := Vector3(dir.x, 0.0, dir.y).rotated(Vector3.UP, rotation.y)
	_move_target(move * speed * delta)


## Which edges of the window the cursor is at. Not during a drag, which may end there.
func _edge_direction() -> Vector2:
	if not Settings.is_on(&"edge_panning") or not _cursor_inside or Input.get_mouse_button_mask() != 0:
		return Vector2.ZERO
	var at := get_viewport().get_mouse_position()
	var far := get_viewport().get_visible_rect().size - Vector2.ONE * edge_width
	return Vector2(
		float(at.x >= far.x) - float(at.x < edge_width),
		float(at.y >= far.y) - float(at.y < edge_width)
	)


func _handle_zoom(delta: float) -> void:
	var steps := Input.get_axis("camera_zoom_out", "camera_zoom_in") * key_zoom_speed * delta
	_target_distance = clampf(_target_distance * pow(zoom_factor, steps), zoom_min, zoom_max)


func _handle_rotate(delta: float) -> void:
	var turn := Input.get_axis("camera_rotate_right", "camera_rotate_left")
	_target_yaw += deg_to_rad(turn * rotate_speed * delta)
	var tilt := Input.get_axis("camera_tilt_down", "camera_tilt_up")
	if tilt != 0.0:
		_add_tilt(tilt * tilt_speed * delta)


## Zoom in and move towards the ground under the cursor, so the player can
## scroll straight to a spot.
func _zoom_in(mouse_pos: Vector2) -> void:
	var previous := _target_distance
	_target_distance = maxf(_target_distance * zoom_factor, zoom_min)

	mouse_pos = TubeGlass.to_picture(mouse_pos)
	var hit: Variant = Terrain.pick(
		_camera.project_ray_origin(mouse_pos), _camera.project_ray_normal(mouse_pos)
	)
	if hit == null:
		return
	var offset: Vector3 = hit - global_position
	offset.y = 0.0
	# Near the horizon the cursor can point very far away; don't leap there.
	offset = offset.limit_length(previous)
	_move_target(offset * (1.0 - _target_distance / previous))


## Move so that the ground at one screen position ends up at another.
func _drag_ground(from: Vector2, to: Vector2) -> void:
	var before := _target_position
	_move_target(_drag_point(from) - _drag_point(to))
	# Skip the smoothing, which would let the ground slip under the cursor.
	position += _target_position - before


## The ground under a screen position, for dragging. Towards the horizon the
## real spot runs off to infinity, so from SHALLOW_ANGLE on the distance grows
## evenly with the angle instead. That also works above the horizon.
func _drag_point(screen_pos: Vector2) -> Vector3:
	screen_pos = TubeGlass.to_picture(screen_pos)
	var origin := _camera.project_ray_origin(screen_pos)
	var direction := _camera.project_ray_normal(screen_pos)
	var flat := Vector3(direction.x, 0.0, direction.z)
	var angle := atan2(-direction.y, flat.length())
	# Level ground at the height of the pivot is close enough.
	var above := origin.y - _ground
	var distance := above / tan(maxf(angle, SHALLOW_ANGLE))
	if angle < SHALLOW_ANGLE:
		distance += above * (SHALLOW_ANGLE - angle) / pow(sin(SHALLOW_ANGLE), 2.0)
	return Vector3(origin.x, 0.0, origin.z) + flat.normalized() * distance


## Center the view on a spot on the ground.
func go_to(point: Vector3) -> void:
	_move_target(point - _target_position)


## Go to a distance from the ground, smoothly or at once.
func zoom_to(distance: float, at_once: bool = false) -> void:
	_target_distance = clampf(distance, zoom_min, zoom_max)
	if at_once:
		_distance = _target_distance


func _move_target(offset: Vector3) -> void:
	_target_position += offset
	if bounds.has_area():
		_target_position.x = clampf(_target_position.x, bounds.position.x, bounds.end.x)
		_target_position.z = clampf(_target_position.z, bounds.position.y, bounds.end.y)


## Shake the view because of an explosion that reaches this far, or something heavy that fell.
## The further off it is, the less it does. Big ones also shove the drone, see CameraSway.
func shake(at: Vector3, radius: float) -> void:
	var away := _camera.global_position.distance_to(Terrain.lift(at))
	_shake = clampf(_shake + radius * 1.5 / maxf(away, 1.0) - 0.05, _shake, 1.0)
	var off := (_camera.global_position - Terrain.lift(at)).rotated(Vector3.UP, -rotation.y)
	_sway.blast(radius, Vector3(off.x, off.y, -off.z))


## Change the manual tilt, stopping where the final angle reaches its limits.
func _add_tilt(degrees: float) -> void:
	var automatic := _automatic_pitch(_target_distance)
	_target_tilt = clampf(
		automatic + _target_tilt + degrees, pitch_min, pitch_max
	) - automatic


## 0 when fully zoomed in, 1 at overhead_distance and beyond.
func _overhead_amount(distance: float) -> float:
	return smoothstep(0.0, 1.0, inverse_lerp(log(zoom_min), log(overhead_distance), log(distance)))


func _automatic_pitch(distance: float) -> float:
	return lerpf(ground_pitch, overhead_pitch, _overhead_amount(distance))


## Put the camera on its orbit around the pivot. Low down, both the camera and
## the point it aims at are lifted over buildings so the view never ends up
## inside one.
func _place_camera(weight: float) -> void:
	var closeness := 1.0 - _overhead_amount(_distance)
	_pivot_roof = lerpf(_pivot_roof, _roof_height(global_position), weight)
	var focus := Vector3(0.0, (_pivot_roof - position.y + EYE_HEIGHT) * closeness, 0.0)

	var pitch := deg_to_rad(clampf(_automatic_pitch(_distance) + _tilt, pitch_min, pitch_max))
	var camera_pos := focus + Vector3(0.0, sin(pitch), cos(pitch)) * _distance

	_camera_roof = lerpf(_camera_roof, _roof_height(to_global(camera_pos)), weight)
	camera_pos.y = maxf(camera_pos.y, _camera_roof - position.y + CLEARANCE)

	_camera.position = camera_pos
	_camera.basis = Basis.looking_at(focus - camera_pos)
	_camera.rotate_object_local(
		Vector3.RIGHT, -atan(view_shift * tan(deg_to_rad(_camera.fov * 0.5)))
	)


## Height of the ground, or of the roof of the tallest building, at or right next to
## a point.
func _roof_height(point: Vector3) -> float:
	var height := Terrain.height_at(point)
	for x: float in [-CLEARANCE, CLEARANCE]:
		for z: float in [-CLEARANCE, CLEARANCE]:
			var building: Node3D = BuildGrid.get_building_at_world(point + Vector3(x, 0.0, z))
			if building != null and not BuildGrid.is_lowered(building):
				var data: BuildingData = building.get_meta("building_data")
				height = maxf(height, BuildingPlacer.floor_of(building) + data.height)
	return height


func save() -> Dictionary:
	return SaveLinks.pick(self, SAVED)


## Be there at once.
func restore(saved: Dictionary) -> void:
	SaveLinks.put(self, SAVED, saved)
	position = _target_position
	rotation.y = _target_yaw
	_distance = _target_distance
	_tilt = _target_tilt
	_ground = Terrain.height_at(position)
	position.y = _ground
	_pivot_roof = _roof_height(global_position)
	_camera_roof = _ground
	_place_camera(1.0)
