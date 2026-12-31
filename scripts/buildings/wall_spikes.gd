## WallSpikes — the spikes that a wall shows while it has a ThornsAbility. They are added to the
## parts of its model that BuildingLook puts together, as a piece of the same mesh, so that they are
## put up, lowered and damaged along with it. What they are imbued with glows at their tips, and with
## several elements they take turns.
class_name WallSpikes
extends RefCounted

const LENGTH: float = 0.5
const RADIUS: float = 0.1
## How far they point up, as a share of how far they stick out.
const RISES: float = 0.6
const LOW: float = 0.6
const HIGH: float = 1.0
## From the middle of a wall to where they come out of it.
const SIDE: float = 0.33
const POST: float = 0.38
## Pale metal, on the tile of the other metal of a wall.
const COLOR := Color(0.97, 0.95, 0.9, 0.4)

## Along each part, where a spike comes out on both of its sides.
const ALONG: Dictionary = {
	"straight": [-0.36, -0.12, 0.12, 0.36],
	"arm": [0.44],
	"diagonal": [0.44, 0.64],
}

static var _made: Dictionary = {}   # [Mesh, elements] -> the same with spikes


## Whether a type of building shows them.
static func has(data: BuildingData) -> bool:
	return data.is_wall() and ThornsAbility.of(data) != null


## What they are imbued with.
static func elements_of(data: BuildingData) -> Array[Element]:
	return ThornsAbility.of(data).elements


## The mesh of a part with its spikes.
static func on(mesh: Mesh, part: String, elements: Array[Element]) -> Mesh:
	var kind := [mesh, elements]
	if not _made.has(kind):
		_made[kind] = _add_to(mesh, _places_on(part), elements)
	return _made[kind]


## Each as [where it comes out, where it points].
static func _places_on(part: String) -> Array[Array]:
	var result: Array[Array] = []
	if part == "post":
		for i: int in range(8):
			var out := Vector3.RIGHT.rotated(Vector3.UP, (i + 0.5) * PI * 0.25)
			result.append([out * POST + Vector3.UP * (LOW if i % 2 == 0 else HIGH), out])
	for i: int in range(ALONG.get(part, []).size()):
		for side: float in [-1.0, 1.0]:
			result.append([
				Vector3(ALONG[part][i], LOW if i % 2 == 0 else HIGH, SIDE * side),
				Vector3(0.0, 0.0, side)])
	return result


static func _add_to(mesh: Mesh, places: Array[Array], elements: Array[Element]) -> Mesh:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var light: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tint: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var tile: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tile_size := tile.size() / vertices.size()
	for number: int in range(places.size()):
		var place := places[number]
		var tip_color := COLOR
		if not elements.is_empty():
			tip_color = elements[number % elements.size()].color
			# As art/kit.py stores colors: their square root, and the tile.
			tip_color = Color(sqrt(tip_color.r), sqrt(tip_color.g), sqrt(tip_color.b), COLOR.a)
		var out: Vector3 = place[1]
		var way := (out + Vector3.UP * RISES).normalized()
		var across := out.cross(Vector3.UP).normalized()
		var up := across.cross(way).normalized()
		var tip: Vector3 = place[0] + way * LENGTH
		for i: int in range(4):
			var first: Vector3 = place[0] + (
				across * cos(i * PI * 0.5) + up * sin(i * PI * 0.5)) * RADIUS
			var second: Vector3 = place[0] + (
				across * cos((i + 1) * PI * 0.5) + up * sin((i + 1) * PI * 0.5)) * RADIUS
			var normal := (tip - first).cross(second - first).normalized()
			# The front of a triangle is where its corners go clockwise.
			var corners: Array[Vector3] = [first, tip, second]
			if normal.dot((first + second) * 0.5 - place[0]) < 0.0:
				normal = -normal
			else:
				corners.reverse()
			for corner: Vector3 in corners:
				index.append(vertices.size())
				vertices.append(corner)
				normals.append(normal)
				tangents.append_array([across.x, across.y, across.z, 1.0])
				var is_tip := corner == tip
				colors.append(tip_color if is_tip else COLOR)
				light.append(Vector2(0.9 if is_tip and not elements.is_empty() else 0.0, 0.6))
				tint.append(Vector2.ZERO)
				for j: int in range(tile_size):
					tile.append([corner.x + corner.z, corner.y, 0.0, 0.0][j])
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = light
	arrays[Mesh.ARRAY_TEX_UV2] = tint
	arrays[Mesh.ARRAY_CUSTOM0] = tile
	arrays[Mesh.ARRAY_INDEX] = index
	var result := ArrayMesh.new()
	var kind := Mesh.ARRAY_CUSTOM_RG_FLOAT if tile_size == 2 else (
		Mesh.ARRAY_CUSTOM_RGB_FLOAT if tile_size == 3 else Mesh.ARRAY_CUSTOM_RGBA_FLOAT)
	result.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, kind << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return result
