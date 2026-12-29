## SceneryField — draws what is scattered over the map, such as rocks and trees, as each
## type's data file says, and the clutter of the ground, such as grass. Plants sway in the wind.
## Enemies walk over and between it, except for what has a BlockAbility.
class_name SceneryField
extends Node3D

## Cells along the side of a chunk. Chunks that are off screen aren't drawn.
const CHUNK: int = 32
## Clutter further from the camera than this isn't drawn, because it is too small to see.
const CLUTTER_SEEN: float = 75.0
## The size of what has almost been used up, compared with what is untouched.
const USED_UP: float = 0.45

# Set by main.gd before add_child.
var map: MapData = null
var weather: Weather = null
## Tint of the ground, which grass takes on.
var ground_tint: Color = Color.WHITE

## Vector3i of a chunk and the number of a part -> MultiMesh.
var _meshes: Dictionary = {}
var _parts: Array[SceneryPart] = []
var _part_meshes: Array[Mesh] = []
var _part_materials: Array[Material] = []
## Parts of clutter, which throw no shadows.
var _clutter: Dictionary = {}   # SceneryPart -> true

## Cell -> what is drawn there.
var _things: Dictionary = {}
## Cell -> the places of what stands there, in the order that _place goes through them: the
## key of a multimesh, and the number in it.
var _places: Dictionary = {}


func _ready() -> void:
	var counts: Dictionary = {}   # key of a multimesh -> pieces so far
	for y: int in range(BuildGrid.GRID_SIZE):
		for x: int in range(BuildGrid.GRID_SIZE):
			var cell := Vector2i(x, y)
			var thing := map.shown_scenery_at(cell)
			if thing == null and not map.cleared.has(cell):
				thing = _clutter_at(cell)
			if thing == null or thing.pieces == 0:
				continue
			var places: Array = []
			var variation := _variation(cell)
			for piece: int in range(thing.pieces):
				for part: SceneryPart in _parts_of(thing, variation):
					var key := Vector3i(x / CHUNK, y / CHUNK, _number(part))
					places.append([key, counts.get(key, 0)])
					counts[key] = counts.get(key, 0) + 1
			_things[cell] = thing
			_places[cell] = places
	for key: Vector3i in counts:
		_meshes[key] = _add_multimesh(key, counts[key])
	for cell: Vector2i in _places:
		_place(cell)
	for cell: Vector2i in map.cleared:
		if not _places.has(cell):
			_leave_remains(cell, map.scenery_types[map.cleared[cell]])
	# Every building that comes or goes shapes the ground around it.
	Terrain.reshaped.connect(_on_reshaped)
	# A site has shaped the ground already, but only a finished building covers it.
	BuildGrid.building_registered.connect(
		func(building: Node3D, _data: BuildingData, cell: Vector2i) -> void:
			_on_reshaped(Rect2i(cell, BuildGrid.size_of(building))))
	Terrain.cleared.connect(_on_cleared)
	Terrain.gathered_from.connect(func(cell: Vector2i) -> void:
		if _places.has(cell):
			_place(cell))


## Vary each cell, but the same way every time.
func _variation(cell: Vector2i) -> RandomNumberGenerator:
	var variation := RandomNumberGenerator.new()
	variation.seed = hash(cell)
	return variation


func _clutter_at(cell: Vector2i) -> SceneryData:
	var type := map.type_at(cell)
	if type.clutter == null or map.is_known_settled(cell):
		return null
	if _variation(cell + Vector2i(1000, 0)).randf() >= type.clutter_share:
		return null
	for part: SceneryPart in type.clutter.parts + type.clutter.variants:
		_clutter[part] = true
	return type.clutter


## What one piece is made of.
func _parts_of(thing: SceneryData, variation: RandomNumberGenerator) -> Array[SceneryPart]:
	var result: Array[SceneryPart] = thing.parts.duplicate()
	if not thing.variants.is_empty():
		result.append(thing.variants[variation.randi_range(0, thing.variants.size() - 1)])
	return result


func _number(part: SceneryPart) -> int:
	var number := _parts.find(part)
	if number < 0:
		number = _parts.size()
		_parts.append(part)
		_part_meshes.append(part.get_mesh())
		var material := part.make_material(weather)
		if part.sways:
			(material as ShaderMaterial).set_shader_parameter("ground_tint", ground_tint)
		_part_materials.append(material)
	return number


func _add_multimesh(key: Vector3i, count: int) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _part_meshes[key.z]
	multimesh.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = _part_materials[key.z]
	# Around its middle, because that is where its distance is measured from.
	node.position = _middle(key)
	if _clutter.has(_parts[key.z]):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = CLUTTER_SEEN
	add_child(node)
	return multimesh


func _middle(key: Vector3i) -> Vector3:
	return Vector3(key.x + 0.5, 0.0, key.y + 0.5) * CHUNK


func _on_reshaped(area: Rect2i) -> void:
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if _places.has(Vector2i(x, y)):
				_place(Vector2i(x, y))


## What stood there is gone for good, except for what it leaves behind.
func _on_cleared(cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		if not _places.has(cell):
			continue
		for place: Array in _places[cell]:
			_meshes[place[0]].set_instance_transform(
				place[1], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
			)
		var thing: SceneryData = _things[cell]
		_things.erase(cell)
		_places.erase(cell)
		_leave_remains(cell, thing)


func _leave_remains(cell: Vector2i, thing: SceneryData) -> void:
	# The natives cleared the ground they live on long ago.
	if thing.remains != null and not map.is_known_settled(cell):
		_leave(cell, thing.remains)


## Show what is left on a cell. As it goes through the pieces in the same way, a stump comes
## where the tree was.
func _leave(cell: Vector2i, remains: SceneryData) -> void:
	var places: Array = []
	var variation := _variation(cell)
	for piece: int in range(remains.pieces):
		for part: SceneryPart in _parts_of(remains, variation):
			var key := Vector3i(cell.x / CHUNK, cell.y / CHUNK, _number(part))
			if not _meshes.has(key):
				# Room for a chunk full of them, of which only those that are there are drawn.
				_meshes[key] = _add_multimesh(key, CHUNK * CHUNK * remains.pieces)
				_meshes[key].visible_instance_count = 0
			var multimesh: MultiMesh = _meshes[key]
			places.append([key, multimesh.visible_instance_count])
			multimesh.visible_instance_count += 1
	_things[cell] = remains
	_places[cell] = places
	_place(cell)


## Draw what stands on a cell, or nothing if it has been built over.
func _place(cell: Vector2i) -> void:
	var thing: SceneryData = _things[cell]
	var places: Array = _places[cell]
	var variation := _variation(cell + Vector2i(0, 1000))
	var middle := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	var is_covered := BuildGrid.is_occupied(cell)
	var deposit := DepositAbility.of(thing)
	var left := 1.0
	if deposit != null and map.scenery_at(cell) == thing:
		left = lerpf(USED_UP, 1.0, float(map.amount_at(cell)) / deposit.amount)
	var first := variation.randf_range(0.0, TAU)
	var parts := places.size() / thing.pieces
	for piece: int in range(thing.pieces):
		# Around the middle of the cell, so that they don't stand in each other.
		var turn := first + (piece + variation.randf_range(-0.2, 0.2)) * TAU / thing.pieces
		var way := Vector3.RIGHT.rotated(Vector3.UP, turn)
		var at := Terrain.lift(middle + way * variation.randf_range(0.2, 0.42))
		var basis := Basis(Vector3.UP, variation.randf_range(0.0, TAU))
		var size := variation.randf_range(thing.min_size, thing.max_size) * left
		if is_covered:
			size = 0.0
		basis = basis.scaled(thing.proportions * size)
		for i: int in range(parts):
			var place: Array = places[piece * parts + i]
			var key: Vector3i = place[0]
			_meshes[key].set_instance_transform(place[1], Transform3D(
				basis, at + Vector3(0.0, _parts[key.z].middle * size, 0.0) - _middle(key)
			))
