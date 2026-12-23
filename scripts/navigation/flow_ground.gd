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
var climb: float = CLIMB
## Seconds it takes to turn.
var momentum: float = 0.0
## How far its streams spread out, in cells to each side.
var spread: float = 0.0


var _bumps: FastNoiseLite = null
var _enemy: EnemyData = null


static func create(map: MapData, enemy: EnemyData, run_seed: int) -> FlowGround:
	var result := FlowGround.new()
	result._enemy = enemy
	result.momentum = enemy.momentum
	result.spread = enemy.spread
	result.climb = CLIMB * enemy.terrain_sensitivity
	var size := BuildGrid.GRID_SIZE
	result._bumps = FastNoiseLite.new()
	result._bumps.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	result._bumps.fractal_type = FastNoiseLite.FRACTAL_NONE
	result._bumps.frequency = 1.0 / BUMP_SIZE
	result._bumps.seed = hash([run_seed, enemy.id])
	result.cost.resize(size * size)
	result.drag.resize(size * size)
	result.slide.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			result._read_cell(map, x, y)
	return result


## A copy in which one cell is as the map has it now. Fields that are in use, or being
## made in the background, keep the old one.
func with_changed(map: MapData, cell: Vector2i) -> FlowGround:
	var result := FlowGround.new()
	result._enemy = _enemy
	result._bumps = _bumps
	result.momentum = momentum
	result.spread = spread
	result.climb = climb
	result.cost = cost.duplicate()
	result.drag = drag.duplicate()
	result.slide = slide.duplicate()
	result._read_cell(map, cell.x, cell.y)
	return result


func _read_cell(map: MapData, x: int, y: int) -> void:
	var i := y * BuildGrid.GRID_SIZE + x
	var type := map.types[map.kinds[i]]
	drag[i] = maxf(0.25, 1.0 + (type.drag - 1.0) * _enemy.terrain_sensitivity)
	slide[i] = type.slide * _enemy.terrain_sensitivity
	cost[i] = 0.0
	if not map.is_closed(Vector2i(x, y)):
		var bump := clampf(_bumps.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)
		cost[i] = drag[i] * (1.0 + _enemy.wander * bump)
