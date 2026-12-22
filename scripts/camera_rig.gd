## CameraRig — RTS-style camera.
## Parented to a pivot Node3D in the scene.
## WASD / arrow key pan, Q/E rotate, mouse wheel zoom.
class_name CameraRig
extends Node3D

## Pan speed in world units/second.
@export var pan_speed: float = 20.0
## Rotation speed in degrees/second.
@export var rotate_speed: float = 90.0
## Mouse-wheel zoom amount per step.
@export var zoom_step: float = 2.0
## Minimum distance from ground.
@export var zoom_min: float = 4.0
## Maximum distance from ground.
@export var zoom_max: float = 60.0

# The Camera3D child. Set in _ready().
var _camera: Camera3D = null
# Current zoom distance along the camera arm.
var _zoom_distance: float = 22.0


func _ready() -> void:
	_camera = Camera3D.new()
	add_child(_camera)
	_apply_zoom()
	# Tilt camera down ~55 degrees.
	_camera.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
	_camera.position = Vector3(0.0, 0.0, 0.0)


## Returns the Camera3D node for raycasting in BuildingPlacer.
func get_camera() -> Camera3D:
	return _camera


func _process(delta: float) -> void:
	_handle_pan(delta)
	_handle_rotate(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_distance = clamp(_zoom_distance - zoom_step, zoom_min, zoom_max)
			_apply_zoom()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_distance = clamp(_zoom_distance + zoom_step, zoom_min, zoom_max)
			_apply_zoom()


func _handle_pan(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("camera_pan_up"):
		dir.y -= 1.0
	if Input.is_action_pressed("camera_pan_down"):
		dir.y += 1.0
	if Input.is_action_pressed("camera_pan_left"):
		dir.x -= 1.0
	if Input.is_action_pressed("camera_pan_right"):
		dir.x += 1.0

	if dir == Vector2.ZERO:
		return

	dir = dir.normalized()
	# Pan in the rig's local XZ plane (so it respects yaw rotation).
	var right := global_transform.basis.x
	var forward := Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z).normalized()
	var move := (right * dir.x + forward * -dir.y) * pan_speed * delta
	global_position += move


func _handle_rotate(delta: float) -> void:
	if Input.is_action_pressed("camera_rotate_left"):
		rotate_y(deg_to_rad(rotate_speed * delta))
	if Input.is_action_pressed("camera_rotate_right"):
		rotate_y(deg_to_rad(-rotate_speed * delta))


func _apply_zoom() -> void:
	if _camera == null:
		return
	# Position up and back along the 55° pitch so the camera orbits the pivot
	# at _zoom_distance and its -55° tilt keeps it aimed at the pivot.
	var pitch := deg_to_rad(55.0)
	_camera.position = Vector3(0.0, sin(pitch) * _zoom_distance, cos(pitch) * _zoom_distance)
