## Settlement — a place where natives live. Waves of enemies come from it.
class_name Settlement
extends RefCounted

## What made the natives settle here.
enum Reason { RESOURCES, WATER }

## The cells it covers. Nobody can build on them.
var area: Rect2i = Rect2i()
var reason: Reason = Reason.RESOURCES
## How good the spot is, from 0 to 1. Better ones have more huts.
var worth: float = 0.0
## Steps from the Town Hall, going around cliffs and lakes.
var distance: int = 0
## Where the huts stand, in cells from the map's corner. The fire is in the middle.
var huts: PackedVector2Array = PackedVector2Array()


func center() -> Vector2:
	return Vector2(area.position) + Vector2(area.size) * 0.5


func random_position() -> Vector3:
	var at := Vector2(area.position) + Vector2(area.size) * Vector2(randf(), randf())
	return Vector3(at.x, 0.0, at.y)


## Spots spread evenly across it, to follow where a wave will go.
func sample_positions(count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	# Across the way to the Town Hall, so that the lines start side by side.
	var way := (Vector2(Terrain.map.home) + Vector2.ONE * 0.5 - center()).normalized()
	for i: int in range(count):
		var at := center() + way.orthogonal() * ((i + 0.5) / count - 0.5) * area.size.x
		result.append(Vector3(at.x, 0.0, at.y))
	return result
