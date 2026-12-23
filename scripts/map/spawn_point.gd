## SpawnPoint — a named place on the map where waves can come from. Waves refer to
## it by id.
class_name SpawnPoint
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## The middle, in cells from the map's corner.
@export var center: Vector2 = Vector2.ZERO
## Enemies appear anywhere in an area of this size around the middle.
@export var size: Vector2 = Vector2(12.0, 3.0)


func area() -> Rect2:
	return Rect2(center - size * 0.5, size)


func random_position() -> Vector3:
	var at := area().position + size * Vector2(randf(), randf())
	return Vector3(at.x, 0.0, at.y)


## Spots spread evenly over the longer side, to follow where a wave will go.
func sample_positions(count: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for i: int in range(count):
		var along := ((i + 0.5) / count - 0.5)
		var at := center + (Vector2(size.x * along, 0.0) if size.x >= size.y else Vector2(0.0, size.y * along))
		result.append(Vector3(at.x, 0.0, at.y))
	return result
