## WeatherMaps — maps of the clouds, rain and wind, and how they change over time.
##
## The wind carries clouds and rain along. It turns aside for hills and is stronger on
## top of them. Clouds build up where it blows uphill and over lakes, thin out where it
## blows downhill, and rain when they get thick, which uses them up. Everything that
## drifts in comes from a pattern of fronts that moves with the wind.
##
## The maps are coarser than the build grid and reach past the edges of the terrain, so
## that weather comes from somewhere. The same map and seed give the same weather.
class_name WeatherMaps
extends RefCounted

## Tiles along each side, and the size of a tile in cells.
const TILES: int = 72
const TILE_SIZE: float = 4.0
## Where the maps start, on both axes: this far outside the terrain.
const START: float = (BuildGrid.GRID_SIZE - TILES * TILE_SIZE) * 0.5
## Numbers per tile in the maps.
const CHANNELS: int = 4

## Four numbers per tile, row by row: how cloudy it is and how hard it rains, both from
## 0 to 1, and the wind along X and Z in cells per second.
var maps: PackedFloat32Array = PackedFloat32Array()
## The wind over open ground, and how far it has carried things since the start.
var wind: Vector2 = Vector2.ZERO
var drift: Vector2 = Vector2.ZERO

var _recipe: WeatherRecipe = null
var _time: float = 0.0
var _fronts := FastNoiseLite.new()
var _changes := FastNoiseLite.new()
var _first_angle: float = 0.0

# What the terrain is like, for every tile.
var _slope_x: PackedFloat32Array = PackedFloat32Array()
var _slope_z: PackedFloat32Array = PackedFloat32Array()
var _openness: PackedFloat32Array = PackedFloat32Array()   # factor on the wind's speed
var _water: PackedFloat32Array = PackedFloat32Array()      # share under water


func _init(recipe: WeatherRecipe, map: MapData) -> void:
	_recipe = recipe
	var random := RandomNumberGenerator.new()
	random.seed = map.run_seed
	_first_angle = random.randf_range(0.0, TAU)
	for noise: FastNoiseLite in [_fronts, _changes]:
		noise.seed = random.randi_range(0, 1000000)
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_fronts.frequency = 1.0 / recipe.front_size
	_fronts.fractal_octaves = 3
	_changes.frequency = 1.0
	_changes.fractal_type = FastNoiseLite.FRACTAL_NONE
	_read_terrain(map)

	maps.resize(TILES * TILES * CHANNELS)
	var bias := _spell()
	for y: int in range(TILES):
		for x: int in range(TILES):
			maps[(y * TILES + x) * CHANNELS] = _front(x, y, bias)


## Let time pass, in seconds. The maps are replaced rather than changed.
func advance(delta: float) -> void:
	_time += delta
	wind = _open_wind()
	drift += wind * delta
	var bias := _spell()
	var result := PackedFloat32Array()
	result.resize(maps.size())
	var reach := delta / TILE_SIZE
	var recovery := 1.0 - exp(-delta / _recipe.recovery_time)
	var rain_change := 1.0 - exp(-delta / _recipe.rain_delay)
	for y: int in range(TILES):
		for x: int in range(TILES):
			var tile := y * TILES + x
			var i := tile * CHANNELS
			var slope_x := _slope_x[tile]
			var slope_z := _slope_z[tile]

			# Turn aside for the slope: part of the wind that blows straight up it is lost.
			var speed := _openness[tile] * (1.0 + _recipe.storm_wind * maps[i + 1])
			var wind_x := wind.x * speed
			var wind_z := wind.y * speed
			var climb := wind_x * slope_x + wind_z * slope_z
			if climb > 0.0:
				var steepness := slope_x * slope_x + slope_z * slope_z
				var lost := climb * _recipe.hill_shelter / (steepness + 0.05)
				wind_x -= slope_x * lost
				wind_z -= slope_z * lost

			# What is here now was upwind a moment ago.
			var front := _front(x, y, bias)
			var cloud := front
			var rain := 0.0
			var from_x := x - wind_x * reach
			var from_y := y - wind_z * reach
			if from_x >= 0.0 and from_y >= 0.0 and from_x < TILES - 1 and from_y < TILES - 1:
				var left := int(from_x)
				var top := int(from_y)
				var part_x := from_x - left
				var part_y := from_y - top
				var a := (top * TILES + left) * CHANNELS
				var b := a + CHANNELS
				var c := a + TILES * CHANNELS
				var d := c + CHANNELS
				cloud = lerpf(
					lerpf(maps[a], maps[b], part_x), lerpf(maps[c], maps[d], part_x), part_y
				)
				rain = lerpf(
					lerpf(maps[a + 1], maps[b + 1], part_x),
					lerpf(maps[c + 1], maps[d + 1], part_x), part_y
				)

			cloud += (front - cloud) * recovery
			if climb > 0.0:
				cloud += climb * _recipe.uphill_clouds * delta
			else:
				cloud += climb * _recipe.downhill_drying * cloud * delta
			cloud += _water[tile] * _recipe.lake_clouds * delta
			cloud -= rain * _recipe.rain_drain * delta
			cloud = clampf(cloud, 0.0, 1.0)

			var falling := smoothstep(_recipe.rain_threshold, 1.0, cloud)
			result[i] = cloud
			result[i + 1] = rain + (falling - rain) * rain_change
			result[i + 2] = wind_x
			result[i + 3] = wind_z
	maps = result


## The four numbers at a spot on the ground.
func at(spot: Vector3) -> Vector4:
	var x := clampf((spot.x - START) / TILE_SIZE - 0.5, 0.0, TILES - 1.001)
	var y := clampf((spot.z - START) / TILE_SIZE - 0.5, 0.0, TILES - 1.001)
	var a := (int(y) * TILES + int(x)) * CHANNELS
	var c := a + TILES * CHANNELS
	var above := _tile(a).lerp(_tile(a + CHANNELS), fposmod(x, 1.0))
	var below := _tile(c).lerp(_tile(c + CHANNELS), fposmod(x, 1.0))
	return above.lerp(below, fposmod(y, 1.0))


func _tile(i: int) -> Vector4:
	return Vector4(maps[i], maps[i + 1], maps[i + 2], maps[i + 3])


# ---------------------------------------------------------------------------
# What drives the weather
# ---------------------------------------------------------------------------

func _open_wind() -> Vector2:
	var when := _time / _recipe.wind_change_time
	var angle := _first_angle + _changes.get_noise_2d(when, 0.0) * PI
	var strength := clampf(0.4 + _changes.get_noise_2d(when * 1.7, 100.0) * 0.9, 0.0, 1.0)
	return Vector2.from_angle(angle) * lerpf(_recipe.calm_wind, _recipe.strong_wind, strength)


## How cloudy it is these minutes, over the whole map.
func _spell() -> float:
	return _recipe.cloudiness + (
		_changes.get_noise_2d(_time / _recipe.spell_time, 200.0) * _recipe.spell_strength * 1.5
	)


## The clouds that the fronts bring to a tile, before the terrain changes them.
func _front(x: int, y: int, bias: float) -> float:
	var noise := _fronts.get_noise_3d(
		x * TILE_SIZE - drift.x, y * TILE_SIZE - drift.y, _time * 0.3
	)
	return clampf(bias + noise * 1.3, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Terrain
# ---------------------------------------------------------------------------

## The weather follows the shape of the map by nature. What buildings flatten is too
## small to matter.
func _read_terrain(map: MapData) -> void:
	var heights := PackedFloat32Array()
	heights.resize(TILES * TILES)
	_water.resize(TILES * TILES)
	var size := BuildGrid.GRID_SIZE
	var cells := int(TILE_SIZE)
	for y: int in range(TILES):
		for x: int in range(TILES):
			var corner := Vector2i(x, y) * cells + Vector2i.ONE * int(START)
			var on_map := corner.clamp(Vector2i.ZERO, Vector2i.ONE * (size - cells))
			var total := 0.0
			var wet := 0
			for cell_y: int in range(on_map.y, on_map.y + cells):
				for cell_x: int in range(on_map.x, on_map.x + cells):
					total += map.heights[cell_y * (size + 1) + cell_x]
					if corner == on_map and map.type_at(Vector2i(cell_x, cell_y)).material.is_liquid:
						wet += 1
			heights[y * TILES + x] = total / (cells * cells)
			_water[y * TILES + x] = float(wet) / (cells * cells)
	# The air doesn't follow every step of the ground.
	for i: int in range(2):
		heights = _blur(heights)

	_slope_x.resize(TILES * TILES)
	_slope_z.resize(TILES * TILES)
	_openness.resize(TILES * TILES)
	var top := (map.recipe.levels - 1) * map.recipe.level_height
	for y: int in range(TILES):
		for x: int in range(TILES):
			var i := y * TILES + x
			_slope_x[i] = (_height(heights, x + 1, y) - _height(heights, x - 1, y)) / (2.0 * TILE_SIZE)
			_slope_z[i] = (_height(heights, x, y + 1) - _height(heights, x, y - 1)) / (2.0 * TILE_SIZE)
			_openness[i] = 1.0 + _recipe.ridge_wind * (heights[i] / top - 0.5)


static func _height(heights: PackedFloat32Array, x: int, y: int) -> float:
	return heights[clampi(y, 0, TILES - 1) * TILES + clampi(x, 0, TILES - 1)]


static func _blur(heights: PackedFloat32Array) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(heights.size())
	for y: int in range(TILES):
		for x: int in range(TILES):
			var total := 0.0
			for near_y: int in range(y - 1, y + 2):
				for near_x: int in range(x - 1, x + 2):
					total += _height(heights, near_x, near_y)
			result[y * TILES + x] = total / 9.0
	return result


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Cheap, because advance never changes maps but makes new ones.
func save() -> Dictionary:
	return {"maps": maps, "drift": drift, "time": _time}


func restore(saved: Dictionary) -> void:
	if saved["maps"].size() == maps.size():
		maps = saved["maps"]
	drift = saved["drift"]
	_time = saved["time"]
