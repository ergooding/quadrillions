## EnemyIndex — finds the enemies near a spot without looking at all of them. HordeManager
## fills it every physics frame, before anyone attacks. The search itself is in C++, see
## native/src/swarm.cpp.
class_name EnemyIndex
extends RefCounted

## Holds the natives, and finds them here.
var swarm := Swarm.new()


## Sort in all natives that the swarm has, and native buildings.
func fill(buildings: Array[NativeBuilding]) -> void:
	swarm.set_ground(Terrain.heights())
	swarm.sort(buildings)


## The living enemies within a distance of a spot, and maybe some that are a little further
## away: whoever asks still has to check, for example with AttackAbility.can_reach.
func around(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.around(result, at, distance)
	return result


## Those whose middle is drawn within a radius, which is much quicker for a small one in a
## crowd, and native buildings that may be.
func within(at: Vector3, radius: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.within(result, at, radius)
	return result


## The first so many of within, closest first, and any native buildings that may be.
func closest(at: Vector3, radius: float, most: int) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.closest(result, at, radius, most)
	return result


## Only the native buildings of around.
func houses(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.houses(result, at, distance)
	return result


## Only those of around who have a ShieldAbility.
func shielders(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.shielders(result, at, distance)
	return result


## The native that a building can hit and wants to hit most, or null. Native buildings don't count.
func best_target(
		from: Vector3, height: float, attack: AttackAbility, aim: TowerSystem.Aim,
		goal: Vector3) -> HordeUnit:
	return swarm.best_target(from, height, {
		"longest": attack.longest_reach(height), "least": attack.least_reach,
		"reach": attack.reach, "bonus": attack.height_bonus,
		"is_ranged": attack.is_ranged(), "is_lobbed": attack.is_lobbed,
	}, aim, goal) as HordeUnit
