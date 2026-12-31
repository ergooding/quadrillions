## MapGenerator — makes a map in layers. Each layer may read the ones before it, so
## they always fit together:
##   plateaus -> ramps (read plateaus) -> ground (reads heights and wetness) -> forests -> outcrops (read cliffs) ->
##   starting deposits (read what can be reached) -> reach -> settlements (read deposits,
##   water, how flat it is and reach) -> territories (read all of it) ->
##   finds (read territories) -> amounts of the deposits
## The same recipe and seed always give the same map.
class_name MapGenerator
extends RefCounted

const SIZE: int = BuildGrid.GRID_SIZE
## Maps that are tried before the last one is taken as it is.
const TRIES: int = 20

const PLAIN: int = 0
const MIRE: int = 1
const RAMP: int = 2
const CLIFF: int = 3
const LAKE: int = 4

## The kinds of scattered things, in the order of MapData.scenery_types.
const NOTHING: int = 0
const ROCKS: int = 1
const TREES: int = 2
const DENSE_TREES: int = 3
const DENSE_ROCKS: int = 4
const SQUARE: int = 5

## Plateaus count as connected if their border has at least this many corners.
const OPEN_BORDER: int = 5

## Spots for settlements are tried this many cells apart, and not so close to the edge.
const SPOT_STEP: int = 3
const SPOT_EDGE: int = 4
## Random spots that are tried for each native building, and the room it keeps to the others.
const PLACE_TRIES: int = 60
const PLACE_GAP: float = 0.35
## Random spots that are compared for each territory.
const TERRITORY_TRIES: int = 40
## Random spots that are tried for all loose finds together.
const FIND_TRIES: int = 400

var _recipe: MapRecipe = null
var _map: MapData = null
var _noise_seed: int = 0
## Per corner: the plateau it is on, as a place in _levels, and 1 where a ramp is.
var _plateaus: PackedInt32Array = PackedInt32Array()
var _on_ramp: PackedByteArray = PackedByteArray()
var _levels: PackedInt32Array = PackedInt32Array()
## Per cell: 1 on ramps and just before and after them.
var _kept_clear: PackedByteArray = PackedByteArray()
## Per cell: how much its corners differ in height, and how wet it is.
var _steepness: PackedFloat32Array = PackedFloat32Array()
var _wetness: PackedFloat32Array = PackedFloat32Array()
## Per cell: steps to the Town Hall, where there is a way.
var _steps: PackedInt32Array = PackedInt32Array()
## The middle of where a run starts, in cells: the middle of the map, until settle_around.
var _start: Vector2 = Vector2.ONE * SIZE * 0.5
## The cell from which _find_reach walks: the middle of the map, unless something there is in the
## way by now.
var _reach_from: Vector2i = Vector2i.ONE * (SIZE / 2)
## The scenery and its types before the starting deposits and everything that natives do.
var _wild: PackedByteArray = PackedByteArray()
var _wild_types: Array[SceneryData] = []
var _least_settlements: int = 0
var _most_settlements: int = 0


## With a number of settlements, the map gets exactly as many, on the best spots.
static func generate(
		recipe: MapRecipe, civilization: Civilization, run_seed: int,
		settlements: int = 0) -> MapData:
	return begin(recipe, civilization, run_seed, settlements)._map


## The same, but returns the generator, for settle_around.
static func begin(
		recipe: MapRecipe, civilization: Civilization, run_seed: int,
		settlements: int = 0) -> MapGenerator:
	var generator := MapGenerator.new()
	generator._most_settlements = settlements if settlements > 0 else recipe.most_settlements
	generator._least_settlements = settlements if settlements > 0 else recipe.least_settlements
	for attempt: int in range(TRIES):
		if generator._try(recipe, civilization, run_seed, attempt):
			return generator
	push_warning("MapGenerator: no good map for seed %d" % run_seed)
	return generator


## The map that was made last.
func map() -> MapData:
	return _map


## Let the natives settle anew, now that it is known where on the map the run starts, so that
## none live close to it. The land stays the same, but for the starting deposits. If there are
## too few good spots, they take poorer ones and move closer together.
func settle_around(start: Vector2) -> void:
	_start = start
	for leniency: float in [0.0, 0.5, 1.0]:
		_map.scenery = _wild.duplicate()
		_map.scenery_types = _wild_types.duplicate()
		_map.settlements.clear()
		_map.territories.clear()
		_map.deposits.clear()
		_reach_from = Vector2i.ONE * (SIZE / 2)
		_inhabit(leniency, true)
		if _map.settlements.size() >= _least_settlements:
			return
	push_warning("MapGenerator: too few settlements for seed %d" % _map.run_seed)


## Make a map. Returns whether it is good enough to play on.
func _try(recipe: MapRecipe, civilization: Civilization, run_seed: int, attempt: int) -> bool:
	_recipe = recipe
	_noise_seed = hash([run_seed, attempt])
	_map = MapData.new()
	_map.recipe = recipe
	_map.civilization = civilization
	_map.run_seed = run_seed
	for id: String in ["plain", "mire", "ramp", "cliff", "lake"]:
		_map.types.append(load("res://resources/terrain/%s.tres" % id))
	_map.scenery_types.append(null)
	for id: String in ["rocks", "trees", "dense_trees", "dense_rocks", "square"]:
		_map.scenery_types.append(load("res://resources/scenery/%s.tres" % id))
	_make_plateaus()
	_make_ramps()
	_make_ground()
	var closed := _map.kinds.count(CLIFF) + _map.kinds.count(LAKE)
	var share := float(closed) / (SIZE * SIZE)
	_make_forests()
	_make_outcrops()
	_wild = _map.scenery.duplicate()
	_wild_types = _map.scenery_types.duplicate()
	_inhabit()
	return (
		share >= recipe.least_closed and share <= recipe.most_closed
		and _map.reachable.count(1) >= recipe.least_reachable * SIZE * SIZE
		and _map.settlements.size() >= _least_settlements
	)


## The layers that depend on where the run starts. leniency goes from 0 to 1, see settle_around.
## With keeps_land, a starting deposit on the middle of the map doesn't cut off all the rest.
func _inhabit(leniency: float = 0.0, keeps_land: bool = false) -> void:
	_find_reach()
	_add_starting_deposit(DENSE_ROCKS, 5)
	_add_starting_deposit(DENSE_TREES, 6)
	# Those are in the way too.
	if keeps_land:
		_find_reach_within(_map.reachable.duplicate())
	else:
		_find_reach()
	_make_settlements(leniency)
	_make_territories()
	_make_finds()
	_fill_deposits()


## Work out again what depends on where the Town Hall stands: how far it is to the
## settlements, and so which come first, and who would live too close. Everything else about a
## map stays the same.
static func move_home(map: MapData, home: Vector2i) -> void:
	var generator := MapGenerator.new()
	generator._map = map
	generator._reach_from = home
	map.home = home
	generator._find_reach()
	generator._measure_settlements()
	var town_hall := Vector3(home.x + 0.5, 0.0, home.y + 0.5)
	map.territories = map.territories.filter(func(territory: Territory) -> bool:
		return (
			territory.center.distance_to(town_hall)
			>= territory.radius
				+ maxf(map.recipe.territory_distance, territory.group.home_distance)))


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


func _from_start(x: float, y: float) -> float:
	return Vector2(x, y).distance_to(_start)


## Divide the map into plateaus: every corner belongs to the nearest of many spots, with
## bent borders. So none is too small to build on, and the ground on each is level.
func _make_plateaus() -> void:
	var size := _recipe.plateau_size
	var across := ceili(SIZE / size) + 2
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 1])
	var hills := _noise(0, _recipe.hill_size, 2)
	var top := _recipe.levels - 1
	var spots := PackedVector2Array()
	_levels.clear()
	for row: int in range(across):
		for column: int in range(across):
			var spot := Vector2(
				column - 0.5 + rng.randf_range(-0.32, 0.32), row - 0.5 + rng.randf_range(-0.32, 0.32)
			) * size
			spots.append(spot)
			var level := hills.get_noise_2dv(spot) * 1.25 + 0.5
			_levels.append(clampi(roundi(level * top), 0, top))
	# The last one is the Town Hall's.
	var home := spots.size()
	_levels.append(top / 2)

	var bend_x := _noise(1, 22.0, 2)
	var bend_y := _noise(7, 22.0, 2)
	_plateaus.resize((SIZE + 1) * (SIZE + 1))
	for y: int in range(SIZE + 1):
		for x: int in range(SIZE + 1):
			var at := Vector2(
				x + bend_x.get_noise_2d(x, y) * size * 0.35, y + bend_y.get_noise_2d(x, y) * size * 0.35
			)
			var middle := Vector2(SIZE, SIZE) * 0.5
			# Its border is bent too, but only outwards.
			var room := _recipe.level_ground + absf(bend_x.get_noise_2d(x, y)) * 8.0
			var nearest := home
			if Vector2(x, y).distance_to(middle) > room:
				var column := clampi(floori(at.x / size) + 1, 0, across - 1)
				var row := clampi(floori(at.y / size) + 1, 0, across - 1)
				var least := INF
				for r: int in range(maxi(row - 1, 0), mini(row + 2, across)):
					for c: int in range(maxi(column - 1, 0), mini(column + 2, across)):
						var distance := at.distance_squared_to(spots[r * across + c])
						if distance < least:
							least = distance
							nearest = r * across + c
			_plateaus[y * (SIZE + 1) + x] = nearest


## Cut ramps through the borders of plateaus one level apart. First enough of them that
## every plateau is connected to the Town Hall's, then more by chance.
func _make_ramps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 10])
	var borders := _find_borders()
	var pairs := borders.keys()
	_shuffle(pairs, rng)
	_connect_levels(pairs)
	_map.heights.resize(_plateaus.size())
	for i: int in range(_plateaus.size()):
		_map.heights[i] = _levels[_plateaus[i]] * _recipe.level_height
	_on_ramp.resize(_plateaus.size())
	_on_ramp.fill(0)
	_kept_clear.resize(SIZE * SIZE)
	_kept_clear.fill(0)

	# Grow outwards from the Town Hall. Where plateaus at the same level touch it is open.
	var connected: Dictionary = {_levels.size() - 1: true}
	var is_growing := true
	while is_growing:
		is_growing = false
		var longest := Vector2i(-1, -1)
		for pair: Vector2i in pairs:
			if connected.has(pair.x) == connected.has(pair.y) or borders[pair].size() < OPEN_BORDER:
				continue
			if _levels[pair.x] == _levels[pair.y] or _add_ramp(borders[pair], pair, rng):
				connected[pair.x] = true
				connected[pair.y] = true
				is_growing = true
			elif longest.x < 0 or borders[pair].size() > borders[longest].size():
				longest = pair
		if not is_growing and longest.x >= 0:
			# No ramp fits anywhere. Bring the plateau to the level of the one beside it.
			var to := longest.y if connected.has(longest.x) else longest.x
			_levels[to] = _levels[longest.x if to == longest.y else longest.y]
			for i: int in range(_plateaus.size()):
				if _plateaus[i] == to and _on_ramp[i] == 0:
					_map.heights[i] = _levels[to] * _recipe.level_height
			connected[to] = true
			is_growing = true
	for pair: Vector2i in pairs:
		if rng.randf() < _recipe.ramps:
			_add_ramp(borders[pair], pair, rng)


## Which corners lie on the border between two plateaus, as Vector2i of both -> corners.
func _find_borders() -> Dictionary:
	var result: Dictionary = {}
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var i := y * (SIZE + 1) + x
			for j: int in [i + 1, i + SIZE + 1]:
				var a := _plateaus[i]
				var b := _plateaus[j]
				if a != b:
					var pair := Vector2i(mini(a, b), maxi(a, b))
					if not result.has(pair):
						result[pair] = [] as Array[Vector2i]
					result[pair].append(Vector2i(x, y))
	return result


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept


## Move plateaus up or down until each has a neighbor, on a way to the Town Hall, that is at
## most one level away.
func _connect_levels(pairs: Array) -> void:
	var beside: Dictionary = {}
	for pair: Vector2i in pairs:
		for way: Vector2i in [pair, Vector2i(pair.y, pair.x)]:
			if not beside.has(way.x):
				beside[way.x] = []
			beside[way.x].append(way.y)
	var done: Dictionary = {}
	var next: Array[int] = [_levels.size() - 1]
	while not next.is_empty():
		# As far as it goes without changing anything.
		while not next.is_empty():
			var at: int = next.pop_back()
			done[at] = true
			for other: int in beside.get(at, []):
				if not done.has(other) and absi(_levels[other] - _levels[at]) <= 1:
					next.append(other)
		for pair: Vector2i in pairs:
			if done.has(pair.x) != done.has(pair.y):
				var from := pair.x if done.has(pair.x) else pair.y
				var to := pair.y if from == pair.x else pair.x
				_levels[to] = _levels[from] + signi(_levels[to] - _levels[from])
				next.append(to)
				break


## Cut a ramp through a border, where there is room for one. Returns whether there was.
func _add_ramp(border: Array[Vector2i], pair: Vector2i, rng: RandomNumberGenerator) -> bool:
	if absi(_levels[pair.x] - _levels[pair.y]) != 1:
		return false
	var spots := border.duplicate()
	_shuffle(spots, rng)
	for at: Vector2i in spots:
		var up := _way_up(at)
		if up != Vector2.ZERO and _has_room(at, up, mini(_levels[pair.x], _levels[pair.y])):
			_cut_ramp(at, up, mini(_levels[pair.x], _levels[pair.y]))
			return true
	return false


## The direction in which the ground rises around a corner.
func _way_up(at: Vector2i) -> Vector2:
	var result := Vector2.ZERO
	for x: int in range(-5, 6):
		for y: int in range(-5, 6):
			var corner := at + Vector2i(x, y)
			if not Rect2i(0, 0, SIZE + 1, SIZE + 1).has_point(corner):
				return Vector2.ZERO
			result += Vector2(x, y) * _levels[_plateaus[corner.y * (SIZE + 1) + corner.x]]
	return result.normalized()


## True if a ramp leads from the lower plateau to the upper one and touches no other. The
## border may be crooked in between, because the ramp makes it straight.
func _has_room(at: Vector2i, up: Vector2, low: int) -> bool:
	var side := _recipe.ramp_width / 2 + 1
	var ends := _recipe.ramp_length / 2 + _recipe.ramp_clearance
	for along: int in range(-ends, ends + 1):
		for across: int in range(-side, side + 1):
			var corner := Vector2i((Vector2(at) + up * along + up.orthogonal() * across).round())
			if not Rect2i(2, 2, SIZE - 3, SIZE - 3).has_point(corner):
				return false
			var i := corner.y * (SIZE + 1) + corner.x
			var level := _levels[_plateaus[i]]
			if (
				_on_ramp[i] == 1 or level < low or level > low + 1
				or (along == -ends and level != low) or (along == ends and level != low + 1)
			):
				return false
	return true


func _cut_ramp(at: Vector2i, up: Vector2, low: int) -> void:
	var side := _recipe.ramp_width * 0.5
	var ends := _recipe.ramp_length * 0.5 + _recipe.ramp_clearance
	var around := ceili(ends + side)
	for x: int in range(at.x - around, at.x + around + 1):
		for y: int in range(at.y - around, at.y + around + 1):
			if not Rect2i(0, 0, SIZE + 1, SIZE + 1).has_point(Vector2i(x, y)):
				continue
			var along := (Vector2(x, y) - Vector2(at)).dot(up)
			var across := absf((Vector2(x, y) - Vector2(at)).dot(up.orthogonal()))
			if across > side or absf(along) > ends:
				continue
			_on_ramp[y * (SIZE + 1) + x] = 1
			if x < SIZE and y < SIZE:
				_kept_clear[y * SIZE + x] = 1
			_map.heights[y * (SIZE + 1) + x] = _recipe.level_height * (
				low + clampf(0.5 + along / _recipe.ramp_length, 0.0, 1.0)
			)


## Cliffs where it is steep, and lakes and mire where it is low and wet.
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
			var wet := damp.get_noise_2d(x, y) + (middle_height - low) * 0.05
			_steepness[i] = steep
			_wetness[i] = wet
			var kind := PLAIN
			if steep > _recipe.cliff_slope:
				kind = CLIFF
			elif steep > 0.05:
				kind = RAMP
			elif _kept_clear[i] == 1:
				kind = PLAIN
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
## dense inside that nobody gets through. Ramps stay clear.
func _grow(loose: int, dense: int, cell: Vector2i, density: float, chance: float) -> void:
	var away := _from_middle(cell.x, cell.y)
	var i := cell.y * SIZE + cell.x
	if density <= 0.0 or away < 7.0 or _map.kinds[i] != PLAIN or _kept_clear[i] == 1:
		return
	if density >= 1.0 and away > _recipe.dense_distance:
		_put(dense, cell)
	elif chance <= lerpf(0.35, 0.9, minf(density, 1.0)):
		_put(loose, cell)


## The same as _find_reach, but from any cell of the land that could be reached before from which
## most of it still can be.
func _find_reach_within(land: PackedByteArray) -> void:
	var enough := land.count(1) / 2
	_find_reach()
	if _map.reachable.count(1) >= enough:
		return
	var tried := _map.reachable.duplicate()
	for i: int in range(land.size()):
		var cell := Vector2i(i % SIZE, i / SIZE)
		if land[i] == 0 or tried[i] == 1 or _map.is_closed(cell):
			continue
		_reach_from = cell
		_find_reach()
		if _map.reachable.count(1) >= enough:
			return
		for j: int in range(tried.size()):
			tried[j] |= _map.reachable[j]


## Walk outwards from _reach_from, which is the Town Hall once it has landed, to every cell that
## has a way there.
func _find_reach() -> void:
	_map.reachable.resize(SIZE * SIZE)
	_map.reachable.fill(0)
	_steps.resize(SIZE * SIZE)
	_steps.fill(0)
	var closed := _map.closed_cells()
	var next := PackedInt32Array([_reach_from.y * SIZE + _reach_from.x])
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


## Both resources must be close to where the run starts, if there is land. If there is too little, a
## patch with a ragged outline is added, which is in the way like any other.
func _add_starting_deposit(kind: int, layer: int) -> void:
	var resource := DepositAbility.of(_map.scenery_types[kind]).resource
	var count := 0
	var nearby := Rect2i(Vector2i(_start), Vector2i.ONE).grow(
		ceili(_recipe.starting_distance)).intersection(Rect2i(0, 0, SIZE, SIZE))
	for x: int in range(nearby.position.x, nearby.end.x):
		for y: int in range(nearby.position.y, nearby.end.y):
			if (
				_from_start(x, y) <= _recipe.starting_distance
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
		var spot := Vector2i((_start + way).floor())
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
			if (
				BuildGrid.contains(Vector2i(x, y))
				and _map.reachable[i] == 1 and _map.scenery[i] == NOTHING
			):
				result.append(Vector2i(x, y))
	return result


## Natives live where there is a lot to collect around them, or on flat land by the
## water. Takes the best spots that are far enough from the Town Hall and each other.
func _make_settlements(leniency: float) -> void:
	var least_worth := _recipe.least_worth * (1.0 - leniency)
	var spacing := _recipe.settlement_spacing * (1.0 - leniency * 0.4)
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
				_from_start(x + side * 0.5, y + side * 0.5) < _recipe.settlement_distance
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
			if spot.worth >= least_worth:
				spots.append(spot)
	spots.sort_custom(func(a: Settlement, b: Settlement) -> bool:
		if a.worth != b.worth:
			return a.worth > b.worth
		return hash([_noise_seed, a.area]) < hash([_noise_seed, b.area]))
	for spot: Settlement in spots:
		if _map.settlements.size() == _most_settlements:
			break
		if _map.settlements.all(func(other: Settlement) -> bool:
			return other.center().distance_to(spot.center()) >= spacing
		):
			_settle(spot, closed_sums)
	# What they cleared is open now.
	_find_reach()
	_measure_settlements()


## Find out how far it is from each settlement to the Town Hall, and put the nearest first.
func _measure_settlements() -> void:
	for settlement: Settlement in _map.settlements:
		var middle := settlement.area.get_center()
		settlement.distance = _steps[middle.y * SIZE + middle.x]
	_map.settlements.sort_custom(func(a: Settlement, b: Settlement) -> bool:
		return a.distance < b.distance)


## Clear the ground of a settlement and decide what stands on it. Better spots have larger ones.
func _settle(spot: Settlement, closed_sums: PackedInt32Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 7, spot.area])
	var richness := clampf(inverse_lerp(_recipe.least_worth, 1.0, spot.worth), 0.0, 1.0)
	var most := roundi(lerpf(0.0, _recipe.settlement_growth, richness))
	for more: int in range(most, 0, -1):
		var larger := spot.area.grow(more)
		if (
			Rect2i(0, 0, SIZE, SIZE).grow(-SPOT_EDGE).encloses(larger)
			and _count(closed_sums, larger) == 0
		):
			spot.area = larger
			break
	for x: int in range(spot.area.position.x, spot.area.end.x):
		for y: int in range(spot.area.position.y, spot.area.end.y):
			var cell := Vector2i(x, y)
			spot.cover[cell] = _map.scenery[y * SIZE + x]
			_put(NOTHING, cell)
	_put(SQUARE, Vector2i(spot.center().floor()))
	var count := roundi(lerpf(_recipe.fewest_buildings, _recipe.most_buildings, richness))
	for type: NativeBuildingData in _pick_buildings(count, rng):
		_place_building(spot, type, rng)
	_map.settlements.append(spot)


## What a settlement is made of: the least of every type, and then by chance.
func _pick_buildings(count: int, rng: RandomNumberGenerator) -> Array[NativeBuildingData]:
	var result: Array[NativeBuildingData] = []
	var total := 0.0
	for type: NativeBuildingData in _map.civilization.buildings:
		total += type.frequency
		for i: int in range(type.least):
			result.append(type)
	while result.size() < count and total > 0.0:
		var roll := rng.randf() * total
		for type: NativeBuildingData in _map.civilization.buildings:
			roll -= type.frequency
			if roll < 0.0:
				result.append(type)
				break
	return result


## Put a building where there is room around the square. If there is none, it is left out.
func _place_building(spot: Settlement, type: NativeBuildingData, rng: RandomNumberGenerator) -> void:
	var margin := type.radius + 0.1
	for i: int in range(PLACE_TRIES):
		var at := Vector2(spot.area.position) + Vector2(
			rng.randf_range(margin, spot.area.size.x - margin),
			rng.randf_range(margin, spot.area.size.y - margin)
		)
		if at.distance_to(spot.center()) < type.radius + 1.0:
			continue
		if spot.places.any(func(other: Settlement.Place) -> bool:
			return other.at.distance_to(at) < other.data.radius + type.radius + PLACE_GAP
		):
			continue
		var place := Settlement.Place.new()
		place.data = type
		place.at = at
		spot.places.append(place)
		return


## Say how much every cell holds, and which of them make up one deposit.
func _fill_deposits() -> void:
	_map.amounts.resize(SIZE * SIZE)
	_map.deposit_of.resize(SIZE * SIZE)
	_map.deposit_of.fill(-1)
	var parts: Array[DepositAbility] = []
	for type: SceneryData in _map.scenery_types:
		parts.append(DepositAbility.of(type) if type != null else null)
	for start: int in range(SIZE * SIZE):
		var part := parts[_map.scenery[start]]
		if part == null or _map.deposit_of[start] >= 0:
			continue
		var deposit := Deposit.new()
		deposit.resource = part.resource
		var number := _map.deposits.size()
		_map.deposits.append(deposit)
		_map.deposit_of[start] = number
		var next: Array[int] = [start]
		var sum := Vector2i.ZERO
		while not next.is_empty():
			var i: int = next.pop_back()
			var cell := Vector2i(i % SIZE, i / SIZE)
			_map.amounts[i] = parts[_map.scenery[i]].amount
			deposit.cells.append(cell)
			deposit.full += _map.amounts[i]
			sum += cell
			for y: int in range(maxi(cell.y - Deposit.GAP, 0), mini(cell.y + Deposit.GAP + 1, SIZE)):
				for x: int in range(maxi(cell.x - Deposit.GAP, 0), mini(cell.x + Deposit.GAP + 1, SIZE)):
					var j := y * SIZE + x
					if _map.deposit_of[j] >= 0:
						continue
					var other := parts[_map.scenery[j]]
					if other != null and other.resource == deposit.resource:
						_map.deposit_of[j] = number
						next.append(j)
		deposit.amount = deposit.full
		var middle := Vector2(sum) / deposit.cells.size()
		var nearest := INF
		for cell: Vector2i in deposit.cells:
			var away := middle.distance_squared_to(cell)
			if away < nearest:
				nearest = away
				deposit.middle = cell


## Large natives and small groups live between the settlements, where there is something worth
## guarding: deposits and ramps.
func _make_territories() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 12])
	var worth := PackedByteArray()
	worth.resize(SIZE * SIZE)
	for i: int in range(SIZE * SIZE):
		worth[i] = 1 if _map.scenery[i] != NOTHING or _map.kinds[i] == RAMP else 0
	var sums := _sum_up(worth)
	for settlement: Settlement in _map.settlements:
		if rng.randf() < _recipe.guarded_settlements:
			_add_territory(NativeGroup.Zone.SETTLEMENT, settlement, sums, rng)
	for i: int in range(_recipe.most_territories):
		_add_territory(
			NativeGroup.Zone.NEAR if i % 2 == 0 else NativeGroup.Zone.FAR, null, sums, rng)


## Put a group on the best of a few spots in a zone, or nowhere if none will do.
func _add_territory(
		zone: NativeGroup.Zone, beside: Settlement, sums: PackedInt32Array,
		rng: RandomNumberGenerator) -> void:
	var group := _pick_group(zone, rng)
	if group == null:
		return
	var best := Vector2i(-1, -1)
	var most := -1
	for i: int in range(TERRITORY_TRIES):
		var cell := Vector2i(rng.randi_range(6, SIZE - 7), rng.randi_range(6, SIZE - 7))
		if beside != null:
			var out := beside.area.size.x * 0.5 + rng.randf_range(5.0, 10.0)
			cell = Vector2i((beside.center() + Vector2.RIGHT.rotated(rng.randf() * TAU) * out).floor())
		var count := _count(sums, Rect2i(cell, Vector2i.ONE).grow(int(group.radius)))
		if count > most and _can_live(cell, zone):
			most = count
			best = cell
	if best.x < 0:
		return
	var territory := Territory.new()
	territory.center = Vector3(best.x + 0.5, 0.0, best.y + 0.5)
	territory.radius = group.radius
	territory.group = group
	_map.territories.append(territory)


func _pick_group(zone: NativeGroup.Zone, rng: RandomNumberGenerator) -> NativeGroup:
	var groups := _recipe.native_groups.filter(func(group: NativeGroup) -> bool:
		return group.zone == zone)
	var total := 0.0
	for group: NativeGroup in groups:
		total += group.frequency
	var roll := rng.randf() * total
	for group: NativeGroup in groups:
		roll -= group.frequency
		if roll < 0.0:
			return group
	return null


## True if there is a way to a cell, room around it, and nobody else close by.
func _can_live(cell: Vector2i, zone: NativeGroup.Zone) -> bool:
	if not Rect2i(2, 2, SIZE - 4, SIZE - 4).has_point(cell):
		return false
	for x: int in range(cell.x - 1, cell.x + 2):
		for y: int in range(cell.y - 1, cell.y + 2):
			if _map.reachable[y * SIZE + x] == 0:
				return false
	var away := _from_start(cell.x, cell.y)
	if away < _recipe.landing_radius:
		return false
	if zone != NativeGroup.Zone.SETTLEMENT:
		if (away >= _recipe.far_distance) != (zone == NativeGroup.Zone.FAR):
			return false
		var too_close := _map.settlements.any(func(settlement: Settlement) -> bool:
			return settlement.area.grow(8).has_point(cell))
		if too_close:
			return false
	elif _map.is_settled(cell):
		return false
	var at := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
	return _map.territories.all(func(other: Territory) -> bool:
		return other.center.distance_to(at) >= _recipe.territory_spacing)


## Put what the player's units can take beside the natives of every territory, and more of it
## anywhere else.
func _make_finds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_noise_seed, 13])
	var taken: Array[Vector2i] = []
	if not _recipe.guarded_finds.is_empty():
		for territory: Territory in _map.territories:
			var middle := BuildGrid.world_to_cell(territory.center)
			for i: int in range(FIND_TRIES):
				var cell := middle + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-3, 3))
				if cell != middle and _is_bare(cell):
					_put_find(cell, _recipe.guarded_finds, rng)
					taken.append(cell)
					break
	if _recipe.loose_finds.is_empty():
		return
	var count := 0
	for i: int in range(FIND_TRIES):
		if count >= _recipe.most_loose_finds:
			return
		var cell := Vector2i(rng.randi_range(4, SIZE - 5), rng.randi_range(4, SIZE - 5))
		var at := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		if (
			_is_bare(cell)
			and _from_start(cell.x, cell.y) >= _recipe.landing_radius + _recipe.find_distance
			and not _map.settlements.any(func(settlement: Settlement) -> bool:
				return settlement.area.grow(8).has_point(cell))
			and _map.territories.all(func(other: Territory) -> bool: return not other.has_spot(at))
			and taken.all(func(other: Vector2i) -> bool:
				return Vector2(other - cell).length() >= _recipe.find_spacing)
		):
			_put_find(cell, _recipe.loose_finds, rng)
			taken.append(cell)
			count += 1


## True if a cell is flat, can be reached and has nothing on it.
func _is_bare(cell: Vector2i) -> bool:
	if not Rect2i(0, 0, SIZE, SIZE).has_point(cell):
		return false
	var i := cell.y * SIZE + cell.x
	return (
		_map.kinds[i] == PLAIN and _map.scenery[i] == NOTHING and _map.reachable[i] == 1
		and not _map.is_settled(cell))


func _put_find(cell: Vector2i, choices: Array[SceneryData], rng: RandomNumberGenerator) -> void:
	var thing: SceneryData = choices[rng.randi_range(0, choices.size() - 1)]
	if thing not in _map.scenery_types:
		_map.scenery_types.append(thing)
	_map.scenery[cell.y * SIZE + cell.x] = _map.scenery_types.find(thing)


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
