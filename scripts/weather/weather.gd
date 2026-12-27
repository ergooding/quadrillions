## Weather — clouds that dim the light, rain, and wind for things that sway.
## WeatherMaps works out where they are. They only change how things look, and how Fire
## spreads.
##
## The maps are made one step ahead in the background, and shaders blend from the last
## step to the next. While the game is paused the weather stands still.
class_name Weather
extends Node3D

## A step of so many seconds is done. Only while this is emitted can others call at.
signal stepped(time: float)

## Seconds of game time between two steps of the maps.
const STEP: float = 0.5
## After so many times that long, the game waits for a step that isn't ready.
const LATEST: float = 1.5
## Seconds of weather that have passed before the run starts, so that hills and lakes
## have already shaped it, and in what steps.
const EARLIER: float = 40.0
const EARLIER_STEP: float = 2.0
const DROPS: int = 14000
## How fast rain falls, in cells per second.
const FALL_SPEED: float = 16.0
## How dark shadows are under a thick cloud, compared to in the sun.
const CLOUDED_SHADOWS: float = 0.45

## Set by main.gd before add_child.
var recipe: WeatherRecipe = null
var map: MapData = null
var camera_rig: CameraRig = null
var sun: DirectionalLight3D = null

var _maps: WeatherMaps = null
var _task: int = -1
## Game time since the step that is being left behind.
var _since_step: float = 0.0
var _time: float = 0.0
var _drift_before: Vector2 = Vector2.ZERO
var _drift_after: Vector2 = Vector2.ZERO
## Copies for this thread, because the next step is made meanwhile.
var _here: Vector4 = Vector4.ZERO
var _before: ImageTexture = null
var _after: ImageTexture = null
var _noise: ImageTexture = null
var _materials: Array[ShaderMaterial] = []
var _rain: MultiMeshInstance3D = null
var _rain_material: ShaderMaterial = null
var _fallen: Vector3 = Vector3.ZERO


func _ready() -> void:
	_maps = WeatherMaps.new(recipe, map)
	for i: int in range(int(EARLIER / EARLIER_STEP)):
		_maps.advance(EARLIER_STEP)
	_before = ImageTexture.create_from_image(_image())
	_drift_before = _maps.drift
	_maps.advance(STEP)
	_after = ImageTexture.create_from_image(_image())
	_drift_after = _maps.drift
	_here = _maps.at(camera_rig.position)

	var noise := FastNoiseLite.new()
	noise.seed = map.run_seed
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var detail := noise.get_seamless_image(256, 256)
	detail.generate_mipmaps()
	_noise = ImageTexture.create_from_image(detail)

	_build_shade()
	_build_rain()
	_start_step()


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


## The weather at a spot on the ground: clouds and rain from 0 to 1, and the wind along x and
## z in cells per second.
func at(spot: Vector3) -> Vector4:
	return _maps.at(spot)


## Make a material that includes weather.gdshaderinc show the current weather.
func follow(material: ShaderMaterial) -> ShaderMaterial:
	_materials.append(material)
	material.set_shader_parameter("weather_start", WeatherMaps.START)
	material.set_shader_parameter("weather_size", WeatherMaps.TILES * WeatherMaps.TILE_SIZE)
	material.set_shader_parameter("weather_noise", _noise)
	_set_maps(material)
	return material


## A material for plants, which sway in the wind. Say how high above the ground the
## middle of the mesh is.
func plant_material(color: Color, middle_height: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/weather/swaying.gdshader")
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("middle_height", middle_height)
	return follow(material)


func _process(delta: float) -> void:
	if not get_tree().paused:
		_pass_time(delta)
	# The camera still moves while the game is paused.
	_surround_camera()


func _pass_time(delta: float) -> void:
	_time += delta
	_since_step += delta
	# If the other threads are busy, it may be a little late rather than hold up the game.
	if _since_step >= STEP and (
		WorkerThreadPool.is_task_completed(_task) or _since_step >= STEP * LATEST
	):
		_finish_step()
		# After a long frame the weather falls behind rather than catching up.
		_since_step = fmod(_since_step, STEP)
		_start_step()
	var blend := minf(_since_step / STEP, 1.0)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("weather_blend", blend)
		material.set_shader_parameter("weather_drift", _drift_before.lerp(_drift_after, blend))
		material.set_shader_parameter("weather_time", _time)

	var movement := _rain_movement()
	_fallen += movement * delta / _box_size()
	_fallen = _fallen.posmod(1.0)
	sun.shadow_opacity = move_toward(
		sun.shadow_opacity, lerpf(1.0, CLOUDED_SHADOWS, smoothstep(0.35, 0.8, _here.x)), delta * 0.2
	)


# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------

func _start_step() -> void:
	_task = WorkerThreadPool.add_task(_maps.advance.bind(STEP), true, "Weather")


func _finish_step() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var oldest := _before
	_before = _after
	_after = oldest
	_after.update(_image())
	_drift_before = _drift_after
	_drift_after = _maps.drift
	_here = _maps.at(camera_rig.position)
	stepped.emit(STEP)
	for material: ShaderMaterial in _materials:
		_set_maps(material)


func _set_maps(material: ShaderMaterial) -> void:
	material.set_shader_parameter("weather_before", _before)
	material.set_shader_parameter("weather_after", _after)


func _image() -> Image:
	return Image.create_from_data(
		WeatherMaps.TILES, WeatherMaps.TILES, false, Image.FORMAT_RGBAF, _maps.maps.to_byte_array()
	)


# ---------------------------------------------------------------------------
# Clouds and rain
# ---------------------------------------------------------------------------

func _build_shade() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/weather/cloud_shade.gdshader")
	material.render_priority = Material.RENDER_PRIORITY_MIN
	var node := MeshInstance3D.new()
	node.name = "CloudShade"
	node.mesh = quad
	node.material_override = follow(material)
	_never_cull(node)
	add_child(node)


func _build_rain() -> void:
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.mesh = QuadMesh.new()
	drops.instance_count = DROPS
	_rain_material = ShaderMaterial.new()
	_rain_material.shader = preload("res://scripts/weather/rain.gdshader")
	_rain_material.set_shader_parameter("map_size", float(BuildGrid.GRID_SIZE))
	_rain_material.render_priority = Material.RENDER_PRIORITY_MIN + 1
	_rain = MultiMeshInstance3D.new()
	_rain.name = "Rain"
	_rain.multimesh = drops
	_rain.material_override = follow(_rain_material)
	_never_cull(_rain)
	add_child(_rain)


func _never_cull(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)


## The box with rain grows with the distance of the camera, so that it always fills the
## view with about as many drops.
func _box_size() -> Vector3:
	var distance := camera_rig.get_camera().position.length()
	return Vector3(maxf(36.0, distance * 2.4), maxf(24.0, distance + 12.0), maxf(36.0, distance * 2.4))


## Rain falls faster from far away, or it would seem to hang in the air.
func _rain_movement() -> Vector3:
	var speed := FALL_SPEED + camera_rig.get_camera().position.length() * 0.4
	return Vector3(_here.z * 1.5, -speed, _here.w * 1.5)


func _surround_camera() -> void:
	var size := _box_size()
	var center := camera_rig.position
	center.y += size.y * 0.5 - 12.0
	_rain_material.set_shader_parameter("box_size", size)
	_rain_material.set_shader_parameter("box_center", center)
	_rain_material.set_shader_parameter("fallen", _fallen)
	_rain_material.set_shader_parameter("direction", _rain_movement().normalized())
	_rain_material.set_shader_parameter(
		"streak", 0.6 + camera_rig.get_camera().position.length() * 0.02
	)
