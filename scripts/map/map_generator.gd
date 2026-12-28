## MapGenerator — makes a map in layers. Each layer may read the ones before it, so
## they always fit together:
##   heights -> ground (reads heights and wetness) -> forests -> outcrops (read cliffs) ->
##   starting deposits (read what can be reached) -> reach -> settlements (read deposits,
##   water, how flat it is and reach)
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

## The kinds of scattered things, in the order of MapData.scenery_types.
const NOTHING: int = 0
const ROCKS: int = 1
const TREES: int = 2
const DENSE_TREES: int = 3
const DENSE_ROCKS: int = 4
const HUT: int = 5
const CAMPFIRE: int = 6

## Spots for settlements are tried this many cells apart, and not so close to the edge.
const SPOT_STEP: int = 3
const SPOT_EDGE: int = 4

var _recipe: MapRecipe = null
var _map: MapData = null
var _noise_seed: int = 0
## Per cell: how much its corners differ in height, and how wet it is.
var _steepness: PackedFloat32Array = PackedFloat32Array()
var _wetness: PackedFloat32Array = PackedFloat32Array()
## Per cell: steps to the Town Hall, where there is a way.
var _steps: PackedInt32Array = PackedInt32Array()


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
	_map.scenery_types.append(null)
	for id: String in ["rocks", "trees", "dense_trees", "dense_rocks", "hut", "campfire"]:
		_map.scenery_types.append(load("res://resources/scenery/%s.tres" % id))
	_make_heights()
	_make_ground()
	var closed := _map.kinds.count(CLIFF) + _map.kinds.count(LAKE)
	var share := float(closed) / (SIZE * SIZE)
	_make_forests()
	_make_outcrops()
	_find_reach()
	_add_starting_deposit(DENSE_ROCKS, 5)
	_add_starting_deposit(DENSE_TREES, 6)
	# Those are in the way too.
	_find_reach()
	_make_settlements()
	return (
		share >= recipe.least_closed and share <= recipe.most_closed
		and _map.settlements.size() >= recipe.least_settlements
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


## Trees grow on damp ground that isn't mire.
func _make_forests() -> void:
	_map.scenery.resize(SIZE * SIZE)
	var trees := _noise(4, _recipe.forest_size, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 8])
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var i := y * SIZE + x
			var chance := rng.randf()
			if _wetness[i] < -0.15:
				continue
			var growth := trees.get_noise_2d(x, y) + _wetness[i] * 0.2 - _recipe.timber_rarity
			_grow(TREES, DENSE_TREES, Vector2i(x, y), growth / _recipe.forest_edge, chance)


## Rock comes to the surface beside cliffs, and here and there in the open.
func _make_outcrops() -> void:
	var stones := _noise(3, _recipe.outcrop_size, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 9])
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var cell := Vector2i(x, y)
			var chance := rng.randf()
			var growth := stones.get_noise_2d(x, y) - _recipe.stone_rarity
			if growth + _recipe.cliff_stone <= 0.0:
				continue
			if _is_near_cliff(cell):
				growth += _recipe.cliff_stone
			_grow(ROCKS, DENSE_ROCKS, cell, growth / _recipe.outcrop_edge, chance)


## Put part of a deposit on a cell: loose at its edge, where density is below 1, and so
## dense inside that nobody gets through.
func _grow(loose: int, dense: int, cell: Vector2i, density: float, chance: float) -> void:
	var away := _from_middle(cell.x, cell.y)
	if density <= 0.0 or away < 7.0 or _map.kinds[cell.y * SIZE + cell.x] not in [PLAIN, SCREE]:
		return
	if density >= 1.0 and away > _recipe.dense_distance:
		_put(dense, cell)
	elif chance <= lerpf(0.35, 0.9, minf(density, 1.0)):
		_put(loose, cell)


## Walk outwards from the Town Hall to every cell that has a way there.
func _find_reach() -> void:
	_map.reachable.resize(SIZE * SIZE)
	_map.reachable.fill(0)
	_steps.resize(SIZE * SIZE)
	_steps.fill(0)
	var closed := _map.closed_cells()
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
			if j >= 0 and _map.reachable[j] == 0 and closed[j] == 0:
				_map.reachable[j] = 1
				_steps[j] = _steps[i] + 1
				next.append(j)


func _is_near_cliff(cell: Vector2i) -> bool:
	for reach: int in [1, 3]:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var at := cell + side * reach
			if BuildGrid.contains(at) and _map.kinds[at.y * SIZE + at.x] == CLIFF:
				return true
	return false


## Every map must have both resources close to the Town Hall. If there is too little, a
## patch with a ragged outline is added, which is in the way like any other.
func _add_starting_deposit(kind: int, layer: int) -> void:
	var resource := DepositAbility.of(_map.scenery_types[kind]).resource
	var count := 0
	var nearby := Rect2i(SIZE / 2, SIZE / 2, 1, 1).grow(ceili(_recipe.starting_distance))
	for x: int in range(nearby.position.x, nearby.end.x):
		for y: int in range(nearby.position.y, nearby.end.y):
			if (
				_from_middle(x, y) <= _recipe.starting_distance
				and _map.resource_at(Vector2i(x, y)) == resource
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
		var room := _free_around(spot, 5).size()
		if room > most_room:
			most_room = room
			middle = spot
	var candidates: Array[Dictionary] = []
	for cell: Vector2i in _free_around(middle, 5):
		candidates.append({
			"cell": cell, "distance": Vector2(cell - middle).length() + rng.randf_range(0.0, 1.2)
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.distance < b.distance)
	for candidate: Dictionary in candidates.slice(0, _recipe.starting_deposit):
		_put(kind, candidate.cell)


func _put(kind: int, cell: Vector2i) -> void:
	_map.scenery[cell.y * SIZE + cell.x] = kind


func _free_around(middle: Vector2i, reach: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x: int in range(middle.x - reach, middle.x + reach + 1):
		for y: int in range(middle.y - reach, middle.y + reach + 1):
			var i := y * SIZE + x
			if _map.reachable[i] == 1 and _map.scenery[i] == NOTHING:
				result.append(Vector2i(x, y))
	return result


## Natives live where there is a lot to collect around them, or on flat land by the
## water. Takes the best spots that are far enough from the Town Hall and each other.
func _make_settlements() -> void:
	var deposits := PackedByteArray()
	deposits.resize(SIZE * SIZE)
	var water := PackedByteArray()
	var flat := PackedByteArray()
	# Cliffs and lakes. What grows or lies on a spot is no problem, they clear it.
	var closed := PackedByteArray()
	closed.resize(SIZE * SIZE)
	water.resize(SIZE * SIZE)
	flat.resize(SIZE * SIZE)
	for i: int in range(SIZE * SIZE):
		# Only rocks and trees are there yet.
		deposits[i] = 0 if _map.scenery[i] == NOTHING else 1
		water[i] = 1 if _map.kinds[i] == LAKE else 0
		closed[i] = 1 if _map.types[_map.kinds[i]].is_closed else 0
		var is_firm := _map.reachable[i] == 1 and _map.kinds[i] == PLAIN
		flat[i] = 1 if is_firm and _steepness[i] < _recipe.flat_slope else 0
	var deposit_sums := _sum_up(deposits)
	var water_sums := _sum_up(water)
	var flat_sums := _sum_up(flat)
	var closed_sums := _sum_up(closed)

	var side := _recipe.settlement_size
	var reach := _recipe.settlement_reach
	var spots: Array[Settlement] = []
	for y: int in range(SPOT_EDGE, SIZE - SPOT_EDGE - side, SPOT_STEP):
		for x: int in range(SPOT_EDGE, SIZE - SPOT_EDGE - side, SPOT_STEP):
			var area := Rect2i(x, y, side, side)
			if (
				_from_middle(x + side * 0.5, y + side * 0.5) < _recipe.settlement_distance
				or _count(closed_sums, area) > 0
				or _count(flat_sums, area) < side * side * 0.6
			):
				continue
			var around := area.grow(reach)
			var riches := minf(float(_count(deposit_sums, around)) / _recipe.rich_deposits, 1.0)
			var shore := 0.0
			if _count(water_sums, around) >= _recipe.least_water:
				var land := around.get_area() - _count(water_sums, around)
				var share := float(_count(flat_sums, around)) / land
				shore = minf(share / _recipe.flat_shore, 1.0)
			var spot := Settlement.new()
			spot.area = area
			spot.worth = maxf(riches, shore)
			spot.reason = (
				Settlement.Reason.RESOURCES if riches >= shore else Settlement.Reason.WATER
			)
			if spot.worth >= _recipe.least_worth:
				spots.append(spot)
	spots.sort_custom(func(a: Settlement, b: Settlement) -> bool:
		if a.worth != b.worth:
			return a.worth > b.worth
		return hash([_noise_seed, a.area]) < hash([_noise_seed, b.area]))
	for spot: Settlement in spots:
		if _map.settlements.size() == _recipe.most_settlements:
			break
		if _map.settlements.all(func(other: Settlement) -> bool:
			return other.center().distance_to(spot.center()) >= _recipe.settlement_spacing
		):
			_settle(spot)
	# What they cleared is open now.
	_find_reach()
	for settlement: Settlement in _map.settlements:
		var middle := settlement.area.get_center()
		settlement.distance = _steps[middle.y * SIZE + middle.x]
	_map.settlements.sort_custom(func(a: Settlement, b: Settlement) -> bool:
		return a.distance < b.distance)


func _settle(spot: Settlement) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 7, spot.area])
	for x: int in range(spot.area.position.x, spot.area.end.x):
		for y: int in range(spot.area.position.y, spot.area.end.y):
			_put(NOTHING, Vector2i(x, y))
	_put(CAMPFIRE, Vector2i(spot.center().floor()))
	var count := roundi(lerpf(4.0, 8.0, inverse_lerp(_recipe.least_worth, 1.0, spot.worth)))
	var turn := rng.randf() * TAU
	for i: int in range(count):
		var angle := turn + (i + rng.randf_range(-0.15, 0.15)) * TAU / count
		var away := spot.area.size.x * rng.randf_range(0.34, 0.42)
		var hut := spot.center() + Vector2.from_angle(angle) * away
		spot.huts.append(hut)
		_put(HUT, Vector2i(hut.floor()))
	_map.settlements.append(spot)


## For every corner, the sum of all cells above and to the left of it. With that,
## _count is as fast for a large area as for a small one.
static func _sum_up(cells: PackedByteArray) -> PackedInt32Array:
	var sums := PackedInt32Array()
	sums.resize((SIZE + 1) * (SIZE + 1))
	for y: int in range(SIZE):
		var row := 0
		for x: int in range(SIZE):
			row += cells[y * SIZE + x]
			sums[(y + 1) * (SIZE + 1) + x + 1] = sums[y * (SIZE + 1) + x + 1] + row
	return sums


## The sum over an area, or the part of it that is on the map.
static func _count(sums: PackedInt32Array, area: Rect2i) -> int:
	var on_map := area.intersection(Rect2i(0, 0, SIZE, SIZE))
	var top := on_map.position.y * (SIZE + 1)
	var bottom := on_map.end.y * (SIZE + 1)
	return (
		sums[bottom + on_map.end.x] - sums[bottom + on_map.position.x]
		- sums[top + on_map.end.x] + sums[top + on_map.position.x]
	)
