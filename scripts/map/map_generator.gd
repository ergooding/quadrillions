## MapGenerator — makes a map in layers. Each layer may read the ones before it, so
## they always fit together:
##   heights -> ground (reads heights and wetness) -> reach -> deposits -> spawns
## The same recipe and seed always give the same map.
class_name MapGenerator
extends RefCounted

const SIZE: int = BuildGrid.GRID_SIZE
## Maps that are tried before the last one is taken as it is.
const TRIES: int = 20

const PLAIN: int = 0
const MIRE: int = 1
const SCREE: int = 2
const CLIFF: int = 3
const LAKE: int = 4

## Where each side's enemies come from: [id, name, whether along x, rows from the edge].
const SIDES: Array = [
	["north", "North", true, false], ["south", "South", true, true],
	["west", "West", false, false], ["east", "East", false, true],
]
const SPAWN_LENGTH: int = 9
const SPAWN_DEPTH: int = 3
const SPAWN_EDGE: int = 2

var _recipe: MapRecipe = null
var _map: MapData = null
var _noise_seed: int = 0
## Per cell: how much its corners differ in height, and how wet it is.
var _steepness: PackedFloat32Array = PackedFloat32Array()
var _wetness: PackedFloat32Array = PackedFloat32Array()


static func generate(recipe: MapRecipe, run_seed: int) -> MapData:
	var generator := MapGenerator.new()
	for attempt: int in range(TRIES):
		if generator._try(recipe, run_seed, attempt):
			return generator._map
	push_warning("MapGenerator: no good map for seed %d" % run_seed)
	return generator._map


## Make a map. Returns whether it is good enough to play on.
func _try(recipe: MapRecipe, run_seed: int, attempt: int) -> bool:
	_recipe = recipe
	_noise_seed = hash([run_seed, attempt])
	_map = MapData.new()
	_map.recipe = recipe
	_map.run_seed = run_seed
	for id: String in ["plain", "mire", "scree", "cliff", "lake"]:
		_map.types.append(load("res://resources/terrain/%s.tres" % id))
	_make_heights()
	_make_ground()
	var closed := _map.kinds.count(CLIFF) + _map.kinds.count(LAKE)
	var share := float(closed) / (SIZE * SIZE)
	_find_reach()
	_make_deposits()
	_make_spawns()
	return (
		share >= recipe.least_closed and share <= recipe.most_closed
		and _map.spawns.size() == SIDES.size()
	)


func _noise(layer: int, size: float, octaves: int) -> FastNoiseLite:
	var result := FastNoiseLite.new()
	result.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	result.fractal_type = (
		FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	)
	result.fractal_octaves = octaves
	result.frequency = 1.0 / size
	result.seed = hash([_noise_seed, layer])
	return result


static func _from_middle(x: float, y: float) -> float:
	return Vector2(x - SIZE * 0.5, y - SIZE * 0.5).length()


## Plateaus, with a cliff or a ramp from one to the next.
func _make_heights() -> void:
	var hills := _noise(0, _recipe.hill_size, 3)
	var softness := _noise(1, 40.0, 1)
	var top := _recipe.levels - 1.0
	_map.heights.resize((SIZE + 1) * (SIZE + 1))
	for y: int in range(SIZE + 1):
		for x: int in range(SIZE + 1):
			var level := clampf(hills.get_noise_2d(x, y) * 0.95 + 0.5, 0.0, 1.0) * top
			var hilly := smoothstep(_recipe.level_ground, _recipe.full_hills, _from_middle(x, y))
			level = lerpf(floorf(top * 0.5), level, hilly)
			# How much of the step to the next level is a slope.
			var soft := smoothstep(
				0.5 - _recipe.ramps, 0.95 - _recipe.ramps, softness.get_noise_2d(x, y) + 0.45
			)
			var half := lerpf(0.04, 0.5, soft)
			var step := smoothstep(0.5 - half, 0.5 + half, level - floorf(level))
			_map.heights[y * (SIZE + 1) + x] = (floorf(level) + step) * _recipe.level_height


## Cliffs and scree where it is steep, and lakes and mire where it is low and wet.
func _make_ground() -> void:
	var damp := _noise(2, 34.0, 2)
	var heights := _map.heights
	var middle_height := (_recipe.levels - 1) * 0.5 * _recipe.level_height
	_map.kinds.resize(SIZE * SIZE)
	_steepness.resize(SIZE * SIZE)
	_wetness.resize(SIZE * SIZE)
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var i := y * SIZE + x
			var corner := y * (SIZE + 1) + x
			var a := heights[corner]
			var b := heights[corner + 1]
			var c := heights[corner + SIZE + 1]
			var d := heights[corner + SIZE + 2]
			var low := minf(minf(a, b), minf(c, d))
			var steep := maxf(maxf(a, b), maxf(c, d)) - low
			var wet := damp.get_noise_2d(x, y) + (middle_height - low) * 0.09
			_steepness[i] = steep
			_wetness[i] = wet
			var kind := PLAIN
			if steep > _recipe.cliff_slope:
				kind = CLIFF
			elif steep > _recipe.scree_slope:
				kind = SCREE
			elif low < 0.3 and wet > _recipe.lake_wetness:
				kind = LAKE
			elif wet > _recipe.mire_wetness and _from_middle(x, y) > _recipe.level_ground:
				kind = MIRE
			_map.kinds[i] = kind


## Walk outwards from the Town Hall to every cell that has a way there.
func _find_reach() -> void:
	_map.reachable.resize(SIZE * SIZE)
	_map.reachable.fill(0)
	var next := PackedInt32Array([SIZE / 2 * SIZE + SIZE / 2])
	_map.reachable[next[0]] = 1
	var at := 0
	while at < next.size():
		var i := next[at]
		at += 1
		var x := i % SIZE
		for j: int in [
			i - 1 if x > 0 else -1, i + 1 if x < SIZE - 1 else -1,
			i - SIZE, i + SIZE if i < SIZE * (SIZE - 1) else -1,
		]:
			if j >= 0 and _map.reachable[j] == 0 and _map.kinds[j] < CLIFF:
				_map.reachable[j] = 1
				next.append(j)


## Stone lies below and beside cliffs, and trees grow on damp ground that isn't mire.
func _make_deposits() -> void:
	var stones := _noise(3, 13.0, 2)
	var trees := _noise(4, 15.0, 2)
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var i := y * SIZE + x
			if _map.reachable[i] == 0 or _from_middle(x, y) < 7.0:
				continue
			var cell := Vector2i(x, y)
			if stones.get_noise_2d(x, y) > _recipe.stone_rarity and _is_near_cliff(cell):
				_map.deposits[cell] = Economy.STONE
			elif (
				_map.kinds[i] != MIRE and _wetness[i] > -0.15
				and trees.get_noise_2d(x, y) + _wetness[i] * 0.2 > _recipe.timber_rarity
			):
				_map.deposits[cell] = Economy.TIMBER
	_add_starting_deposit(Economy.STONE, 5)
	_add_starting_deposit(Economy.TIMBER, 6)


func _is_near_cliff(cell: Vector2i) -> bool:
	for reach: int in [1, 3]:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var at := cell + side * reach
			if BuildGrid.contains(at) and _map.kinds[at.y * SIZE + at.x] == CLIFF:
				return true
	return false


## Every map must have both kinds close to the Town Hall. If there is too little, a
## patch with a ragged outline is added.
func _add_starting_deposit(resource: String, layer: int) -> void:
	var count := 0
	for cell: Vector2i in _map.deposits:
		if (
			_map.deposits[cell] == resource
			and _from_middle(cell.x, cell.y) <= _recipe.starting_distance
		):
			count += 1
	if count >= _recipe.starting_deposit:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, layer])
	var middle := Vector2i.ZERO
	var most_room := -1
	# Of a few random spots, take the one with the most room.
	for i: int in range(12):
		var way := Vector2.RIGHT.rotated(rng.randf() * TAU) * (_recipe.starting_distance - 3.0)
		var spot := Vector2i((Vector2.ONE * SIZE * 0.5 + way).floor())
		var room := _free_around(spot, 4).size()
		if room > most_room:
			most_room = room
			middle = spot
	var candidates: Array[Dictionary] = []
	for cell: Vector2i in _free_around(middle, 4):
		candidates.append({
			"cell": cell, "distance": Vector2(cell - middle).length() + rng.randf_range(0.0, 1.2)
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.distance < b.distance)
	for candidate: Dictionary in candidates.slice(0, _recipe.starting_deposit):
		_map.deposits[candidate.cell] = resource


func _free_around(middle: Vector2i, reach: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x: int in range(middle.x - reach, middle.x + reach + 1):
		for y: int in range(middle.y - reach, middle.y + reach + 1):
			var cell := Vector2i(x, y)
			if _map.reachable[y * SIZE + x] == 1 and not _map.deposits.has(cell):
				result.append(cell)
	return result


## On each side, the stretch nearest to the middle that has a way to the Town Hall.
func _make_spawns() -> void:
	for side: Array in SIDES:
		var best := -1
		for from: int in range(SPAWN_EDGE, SIZE - SPAWN_EDGE - SPAWN_LENGTH):
			var is_nearer := best < 0 or _off_middle(from) < _off_middle(best)
			if is_nearer and _is_open(_spawn_area(side, from)):
				best = from
		if best < 0:
			continue
		var area := _spawn_area(side, best)
		var point := SpawnPoint.new()
		point.id = side[0]
		point.display_name = side[1]
		point.center = Vector2(area.get_center()) + Vector2(area.size % 2) * 0.5
		point.size = Vector2(area.size)
		_map.spawns.append(point)


func _off_middle(from: int) -> float:
	return absf(from + SPAWN_LENGTH * 0.5 - SIZE * 0.5)


func _spawn_area(side: Array, from: int) -> Rect2i:
	var depth: int = SIZE - SPAWN_EDGE - SPAWN_DEPTH if side[3] else SPAWN_EDGE
	if side[2]:
		return Rect2i(from, depth, SPAWN_LENGTH, SPAWN_DEPTH)
	return Rect2i(depth, from, SPAWN_DEPTH, SPAWN_LENGTH)


func _is_open(area: Rect2i) -> bool:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if _map.reachable[y * SIZE + x] == 0:
				return false
	return true
