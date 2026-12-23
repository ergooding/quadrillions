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


static func create(map: MapData, enemy: EnemyData, run_seed: int) -> FlowGround:
	var result := FlowGround.new()
	result.momentum = enemy.momentum
	result.spread = enemy.spread
	result.climb = CLIMB * enemy.terrain_sensitivity
	var size := BuildGrid.GRID_SIZE
	var bumps := FastNoiseLite.new()
	bumps.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bumps.fractal_type = FastNoiseLite.FRACTAL_NONE
	bumps.frequency = 1.0 / BUMP_SIZE
	bumps.seed = hash([run_seed, enemy.id])
	result.cost.resize(size * size)
	result.drag.resize(size * size)
	result.slide.resize(size * size)
	for y: int in range(size):
		for x: int in range(size):
			var i := y * size + x
			var type := map.types[map.kinds[i]]
			var drag_here := maxf(0.25, 1.0 + (type.drag - 1.0) * enemy.terrain_sensitivity)
			result.drag[i] = drag_here
			result.slide[i] = type.slide * enemy.terrain_sensitivity
			if type.is_closed:
				continue
			var bump := clampf(bumps.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)
			result.cost[i] = drag_here * (1.0 + enemy.wander * bump)
	return result
