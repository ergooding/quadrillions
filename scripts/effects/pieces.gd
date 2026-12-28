## Pieces — what units are torn into. They fly, bounce off the ground and off walls, spill,
## lie there and sink. UnitDeaths owns it. It is only a look.
##
## Nobody has to make pieces for a model: the scripts in art/ put every model together from
## closed shells, and those that are close to each other become a piece. So any model works,
## with the grafts it has.
class_name Pieces
extends Node3D

## No more than this at once, and of the same part of the same type. The oldest go first.
const MOST: int = 220
const MOST_ALIKE: int = 32
const GRAVITY: float = 18.0
const BOUNCE: float = 0.35
const SKID: float = 0.55
## Slower than this it stays where it hits the ground.
const RESTS_BELOW: float = 1.4
const LIES := Vector2(3.5, 6.0)
const SINKS: float = 1.5
const SINK_SPEED: float = 0.35
## Pieces fly over what is lower than this.
const WALL_HEIGHT: float = 1.2
const DRIP_INTERVAL: float = 0.05
## How far the wounds of building.gdshader cover a piece.
const HARM: float = 0.5


## A part of a type of unit.
class Part:
	var mesh: ArrayMesh = null
	## Where its middle is in the model, and how large it is.
	var middle: Vector3
	var reach: float = 0.0
	var drawn: MultiMesh = null
	var count: int = 0


class Piece:
	var part: Part = null
	var at: Vector3   # height included
	var velocity: Vector3
	var turn: Basis
	var axis: Vector3
	var spin: float = 0.0
	var size: float = 1.0
	var fluid: Color
	var pattern: float = 0.0
	var spills: bool = true
	var has_landed: bool = false
	var drip_left: float = 0.0
	var lies_left: float = 0.0
	var is_resting: bool = false


var shots: Shots = null
var splats: Splats = null

var _parts: Dictionary = {}   # UnitData -> Array of Part
var _pieces: Array[Piece] = []


## Cut up a type, so that nothing has to wait for it when the first one dies. Again when its
## model has changed.
func prepare(data: UnitData, mesh: Mesh, material: Material, count: int) -> void:
	for part: Part in _parts.get(data, []):
		_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.part != part)
	for child: Node in get_children():
		if child.get_meta("type") == data:
			child.queue_free()
	var parts: Array[Part] = []
	for part: Part in _cut(mesh, count):
		part.drawn = MultiMesh.new()
		part.drawn.transform_format = MultiMesh.TRANSFORM_3D
		part.drawn.use_custom_data = true
		part.drawn.mesh = part.mesh
		part.drawn.instance_count = MOST_ALIKE
		part.drawn.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.set_meta("type", data)
		node.multimesh = part.drawn
		node.material_override = material
		var side := float(BuildGrid.GRID_SIZE)
		node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
		add_child(node)
		parts.append(part)
	_parts[data] = parts


## Throw all pieces of a unit, or some of them. place is where its model is, size included.
## push is what they all get, and burst how fast they fly apart.
func scatter(
		data: UnitData, place: Transform3D, push: Vector3, burst: float, fluid: Color,
		spills: bool = true, count: int = 1000) -> void:
	var parts: Array = _parts.get(data, []).duplicate()
	if count < parts.size():
		parts.shuffle()
		parts = parts.slice(0, count)
	var middle := place * Vector3(0.0, data.height / maxf(data.size, 0.01) * 0.4, 0.0)
	for part: Part in parts:
		var piece := Piece.new()
		piece.part = part
		piece.size = place.basis.x.length()
		piece.turn = place.basis.orthonormalized()
		piece.at = place * part.middle
		var out := (piece.at - middle).normalized() + Vector3(
			randf_range(-0.5, 0.5), randf_range(0.3, 1.1), randf_range(-0.5, 0.5))
		# Large pieces are slower.
		var ease := 1.0 / (1.0 + part.reach * piece.size * 0.8)
		piece.velocity = (push + out * burst) * randf_range(0.6, 1.2) * ease
		piece.axis = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
		if not piece.axis.is_normalized():
			piece.axis = Vector3.RIGHT
		piece.spin = randf_range(4.0, 14.0) * ease
		piece.fluid = fluid
		piece.spills = spills
		piece.pattern = float(randi() % 7)
		piece.lies_left = randf_range(LIES.x, LIES.y)
		_pieces.append(piece)
	if _pieces.size() > MOST:
		_pieces = _pieces.slice(-MOST)


func count_pieces() -> int:
	return _pieces.size()


func update(delta: float) -> void:
	if _pieces.is_empty():
		return
	for piece: Piece in _pieces:
		if piece.is_resting:
			piece.lies_left -= delta
			if piece.lies_left < 0.0:
				piece.at.y -= SINK_SPEED * delta * maxf(piece.size, 1.0)
		else:
			_fly(piece, delta)
	_pieces = _pieces.filter(func(piece: Piece) -> bool: return piece.lies_left > -SINKS)
	_draw()


func _fly(piece: Piece, delta: float) -> void:
	piece.velocity.y -= GRAVITY * delta
	var to := piece.at + piece.velocity * delta
	var cell := BuildGrid.world_to_cell(to)
	if cell != BuildGrid.world_to_cell(piece.at) and not BuildGrid.is_free(cell) and (
		to.y < Terrain.height_at(to) + WALL_HEIGHT
	):
		piece.velocity.x *= -BOUNCE
		piece.velocity.z *= -BOUNCE
		to = Vector3(piece.at.x, to.y, piece.at.z)
	piece.at = to
	piece.turn = Basis(piece.axis, piece.spin * delta) * piece.turn
	if piece.spills and not piece.has_landed:
		piece.drip_left -= delta
		if piece.drip_left <= 0.0:
			piece.drip_left = DRIP_INTERVAL
			shots.drip(piece.at, piece.velocity * 0.3, piece.part.reach * piece.size * 0.35, piece.fluid)
	var lowest := Terrain.height_at(to) + piece.part.reach * piece.size * 0.4
	if piece.at.y > lowest or piece.velocity.y > 0.0:
		return
	piece.at.y = lowest
	if not piece.has_landed:
		piece.has_landed = true
		if piece.spills:
			splats.add(
				Vector3(to.x, 0.0, to.z), Vector3(piece.velocity.x, 0.0, piece.velocity.z).normalized(),
				piece.part.reach * piece.size * 0.7, piece.fluid)
	if absf(piece.velocity.y) < RESTS_BELOW:
		piece.is_resting = true
		return
	piece.velocity = Vector3(
		piece.velocity.x * SKID, -piece.velocity.y * BOUNCE, piece.velocity.z * SKID)
	piece.spin *= SKID


func _draw() -> void:
	for parts: Array in _parts.values():
		for part: Part in parts:
			part.count = 0
	for piece: Piece in _pieces:
		var part := piece.part
		if part.count >= MOST_ALIKE:
			continue
		part.drawn.set_instance_transform(
			part.count, Transform3D(piece.turn * piece.size, piece.at))
		part.drawn.set_instance_custom_data(part.count, Color(HARM, piece.pattern, 0.0, 0.0))
		part.count += 1
	for parts: Array in _parts.values():
		for part: Part in parts:
			part.drawn.visible_instance_count = part.count


# ---------------------------------------------------------------------------
# Cutting up a model
# ---------------------------------------------------------------------------

static func _cut(mesh: Mesh, count: int) -> Array[Part]:
	var result: Array[Part] = []
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		corners = arrays[Mesh.ARRAY_INDEX]
	else:
		corners = PackedInt32Array(range(points.size()))
	var shells := _shells_of(points, corners)   # the shell of every triangle
	var middles: Dictionary = {}   # shell -> the sum of its corners, and how many
	for i: int in range(corners.size()):
		var shell := shells[i / 3]
		var so_far: Vector4 = middles.get(shell, Vector4.ZERO)
		var point := points[corners[i]]
		middles[shell] = so_far + Vector4(point.x, point.y, point.z, 1.0)
	for shell: int in middles:
		var sum: Vector4 = middles[shell]
		middles[shell] = Vector3(sum.x, sum.y, sum.z) / sum.w
	var seeds := _spread(middles.values(), count)
	var piece_of: Dictionary = {}
	for shell: int in middles:
		var nearest := 0
		for i: int in range(seeds.size()):
			if seeds[i].distance_squared_to(middles[shell]) < seeds[nearest].distance_squared_to(
				middles[shell]
			):
				nearest = i
		piece_of[shell] = nearest
	for i: int in range(seeds.size()):
		var kept := PackedInt32Array()
		for triangle: int in range(corners.size() / 3):
			if piece_of[shells[triangle]] == i:
				kept.append_array(corners.slice(triangle * 3, triangle * 3 + 3))
		if not kept.is_empty():
			result.append(_part_of(mesh, arrays, kept))
	return result


## Which corners hang together. Those at the same spot do, whatever their normals.
static func _shells_of(points: PackedVector3Array, corners: PackedInt32Array) -> PackedInt32Array:
	var spots: Dictionary = {}
	var spot_of := PackedInt32Array()
	var leads := PackedInt32Array()
	for point: Vector3 in points:
		var key := (point * 1000.0).round()
		if not spots.has(key):
			spots[key] = leads.size()
			leads.append(leads.size())
		spot_of.append(spots[key])
	for i: int in range(0, corners.size(), 3):
		var first := _lead_of(leads, spot_of[corners[i]])
		leads[_lead_of(leads, spot_of[corners[i + 1]])] = first
		leads[_lead_of(leads, spot_of[corners[i + 2]])] = _lead_of(leads, first)
	var result := PackedInt32Array()
	for i: int in range(0, corners.size(), 3):
		result.append(_lead_of(leads, spot_of[corners[i]]))
	return result


static func _lead_of(leads: PackedInt32Array, spot: int) -> int:
	while leads[spot] != spot:
		spot = leads[spot]
	return spot


## So many of the spots, as far from each other as possible.
static func _spread(spots: Array, count: int) -> PackedVector3Array:
	var result := PackedVector3Array([spots[0]])
	while result.size() < mini(count, spots.size()):
		var farthest: Vector3 = spots[0]
		var most := 0.0
		for spot: Vector3 in spots:
			var nearest := INF
			for other: Vector3 in result:
				nearest = minf(nearest, spot.distance_squared_to(other))
			if nearest > most:
				most = nearest
				farthest = spot
		if most == 0.0:
			break
		result.append(farthest)
	return result


static func _part_of(mesh: Mesh, arrays: Array, corners: PackedInt32Array) -> Part:
	var result := Part.new()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var area := AABB(points[corners[0]], Vector3.ZERO)
	for corner: int in corners:
		area = area.expand(points[corner])
	result.middle = area.get_center()
	result.reach = area.size.length() * 0.35
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
	var uvs2: Variant = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: Variant = arrays[Mesh.ARRAY_COLOR]
	var tiles: Variant = arrays[Mesh.ARRAY_CUSTOM0]   # two numbers each, see building.gdshader
	if tiles != null:
		tool.set_custom_format(0, SurfaceTool.CUSTOM_RG_FLOAT)
	for corner: int in corners:
		tool.set_normal(normals[corner])
		if uvs != null:
			tool.set_uv(uvs[corner])
		if uvs2 != null:
			tool.set_uv2(uvs2[corner])
		if colors != null:
			tool.set_color(colors[corner])
		if tiles != null:
			tool.set_custom(0, Color(tiles[corner * 2], tiles[corner * 2 + 1], 0.0))
		tool.add_vertex(points[corner] - result.middle)
	tool.index()
	if uvs != null:
		tool.generate_tangents()
	result.mesh = tool.commit()
	return result
