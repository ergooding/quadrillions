## TerrainPatch — an area of the map with a kind of ground.
class_name TerrainPatch
extends Resource

@export var type: TerrainType = null
@export var center: Vector2i = Vector2i.ZERO
@export var cell_count: int = 40
## Which way is downhill, for ground that slides. (0, 1) is towards the south.
@export var downhill: Vector2 = Vector2.ZERO
