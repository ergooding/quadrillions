## EnemyIndex — finds the enemies near a spot without looking at all of them. HordeManager
## fills it every physics frame, before anyone attacks.
class_name EnemyIndex
extends RefCounted

## Cells along each side of a square that enemies are sorted into.
const SQUARE: int = 4
const SQUARES: int = (BuildGrid.GRID_SIZE + SQUARE - 1) / SQUARE

var _squares: Dictionary = {}   # number of a square -> Array of HordeUnit


func fill(units: Array[HordeUnit]) -> void:
	_squares.clear()
	add(units)


func add(units: Array) -> void:
	for unit: HordeUnit in units:
		var square := (
			clampi(int(unit.position.z) / SQUARE, 0, SQUARES - 1) * SQUARES
			+ clampi(int(unit.position.x) / SQUARE, 0, SQUARES - 1)
		)
		if _squares.has(square):
			_squares[square].append(unit)
		else:
			_squares[square] = [unit]


## The living enemies within a distance of a spot, and maybe some that are a little further
## away: whoever asks still has to check, for example with AttackAbility.can_reach.
func around(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	# Enemies may be drawn, and hit, a little beside where they are sorted. So are the edges of
	# native buildings.
	distance += 2.0
	for y: int in range(
		maxi(floori((at.z - distance) / SQUARE), 0),
		mini(floori((at.z + distance) / SQUARE), SQUARES - 1) + 1
	):
		for x: int in range(
			maxi(floori((at.x - distance) / SQUARE), 0),
			mini(floori((at.x + distance) / SQUARE), SQUARES - 1) + 1
		):
			for unit: HordeUnit in _squares.get(y * SQUARES + x, []):
				if unit.state != HordeUnit.State.DEAD:
					result.append(unit)
	return result
