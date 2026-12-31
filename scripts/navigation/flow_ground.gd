## FlowGround — the ground as one type of enemy experiences it during one run: the
## map's terrain, plus random bumps from the run's seed that give each type its own
## favorite ways. The same map, type and seed always give the same ground.
class_name FlowGround
extends RefCounted

## How far apart the bumps are, in cells.
const BUMP_SIZE: float = 11.0
## How many times longer a cell takes for each unit that enemies climb in it.
const CLIMB: float = 2.0

## Per cell: how long it takes to cross as it seems when choosing a way (0 if it can't
## be crossed), how long it really takes, and how hard slopes push downhill.
var cost: PackedFloat32Array = PackedFloat32Array()
var drag: PackedFloat32Array = PackedFloat32Array()
var slide: PackedFloat32Array = PackedFloat32Array()
## Per cell: 1 if it or a cell beside it can't be crossed, or is off the map.
var tight: PackedByteArray = PackedByteArray()
var climb: float = CLIMB
## Seconds it takes to turn.
var momentum: float = 0.0
## What it does on a straight way, or null.
var charge: ChargeAbility = null
## How far its streams spread out, in cells to each side.
var spread: float = 0.0
## How wide a gap between buildings must be for it, and how wide it likes one to be, in cells.
var needs_gap: int = 1
var likes_gap: int = 1


var _bumps: FastNoiseLite = null
var _enemy: EnemyData = null


static func create(map: MapData, enemy: EnemyData, run_seed: int) -> FlowGround:
	var result := FlowGround.new()
	result._enemy = enemy
	result.momentum = enemy.momentum
	result.charge = ChargeAbility.of(enemy)
	result.spread = enemy.spread
	result.needs_gap = enemy.needs_gap
	result.likes_gap = enemy.likes_gap
	result.climb = CLIMB * enemy.terrain_sensitivity
	var size := BuildGrid.GRID_SIZE
	result._bumps = FastNoiseLite.new()
	result._bumps.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	result._bumps.fractal_type = FastNoiseLite.FRACTAL_NONE
	result._bumps.frequency = 1.0 / BUMP_SIZE
	result._bumps.seed = hash([run_seed, enemy.id])
	# FlowCore does what _read_cell and _find_tight do, for all cells at once.
	var drags := PackedFloat32Array()
	var slides := PackedFloat32Array()
	for type: TerrainType in map.types:
		drags.append(result._drag_of(type))
		slides.append(result._slide_of(type))
	var ground := FlowCore.ground_for(
		size, map.kinds, BuildGrid.closed_ground, drags, slides, result._bumps, enemy.wander)
	result.cost = ground[0]
	result.drag = ground[1]
	result.slide = ground[2]
	result.tight = ground[3]
	return result


## A copy in which some cells are as the map has them now. Fields that are in use, or being
## made in the background, keep the old one.
func with_changed(map: MapData, cells: Array[Vector2i]) -> FlowGround:
	var result := FlowGround.new()
	result._enemy = _enemy
	result._bumps = _bumps
	result.momentum = momentum
	result.charge = charge
	result.spread = spread
	result.needs_gap = needs_gap
	result.likes_gap = likes_gap
	result.climb = climb
	result.cost = cost.duplicate()
	result.drag = drag.duplicate()
	result.slide = slide.duplicate()
	for cell: Vector2i in cells:
		result._read_cell(map, cell.x, cell.y)
	result.tight = tight.duplicate()
	for cell: Vector2i in cells:
		for x: int in range(maxi(cell.x - 1, 0), mini(cell.x + 2, BuildGrid.GRID_SIZE)):
			for y: int in range(maxi(cell.y - 1, 0), mini(cell.y + 2, BuildGrid.GRID_SIZE)):
				result._find_tight(x, y)
	return result


func _find_tight(x: int, y: int) -> void:
	var size := BuildGrid.GRID_SIZE
	var i := y * size + x
	var is_tight := x == 0 or y == 0 or x == size - 1 or y == size - 1
	if not is_tight:
		for row: int in [i - size, i, i + size]:
			if cost[row - 1] == 0.0 or cost[row] == 0.0 or cost[row + 1] == 0.0:
				is_tight = true
	tight[i] = 1 if is_tight else 0


func _read_cell(map: MapData, x: int, y: int) -> void:
	var i := y * BuildGrid.GRID_SIZE + x
	var type := map.types[map.kinds[i]]
	drag[i] = _drag_of(type)
	slide[i] = _slide_of(type)
	cost[i] = 0.0
	if not map.is_closed(Vector2i(x, y)):
		var bump := clampf(_bumps.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)
		cost[i] = drag[i] * (1.0 + _enemy.wander * bump)


func _drag_of(type: TerrainType) -> float:
	return maxf(0.25, 1.0 + (type.drag - 1.0) * _enemy.terrain_sensitivity)


func _slide_of(type: TerrainType) -> float:
	return type.slide * _enemy.terrain_sensitivity
