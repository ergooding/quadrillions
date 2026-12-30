## PROTOTYPE: sorted and searched in C++.
class_name EnemyIndex
extends RefCounted

var swarm := Swarm.new()


func fill(others: Array) -> void:
	swarm.sort(others)


func around(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.around(result, at, distance)
	return result


## Those whose middle is drawn within a radius, and houses that may be.
func within(at: Vector3, radius: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.within(result, at, radius)
	return result


func houses(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.houses(result, at, distance)
	return result


func shielders(at: Vector3, distance: float) -> Array[HordeUnit]:
	var result: Array[HordeUnit] = []
	swarm.shielders(result, at, distance)
	return result
