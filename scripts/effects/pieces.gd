## Pieces — what units and locals are torn into. They fly, bounce off the ground and off walls,
## spill or smoke, lie there and sink. Deaths owns it. It is only a look.
##
## Nobody has to make pieces for a model: the scripts in art/ put every model together from
## closed shells, and those that are close to each other become a piece. So any model works,
## with the grafts it has. What a model says comes loose (`breaks` in art/motion.py) becomes pieces
## of its own, which can fall off somebody who lives on.
##
## Every piece keeps its place in a MultiMesh, and one that lies still costs next to nothing.
class_name Pieces
extends Node3D

## No more than this at once, and of the same part of the same type. The oldest go first.
const MOST: int = 240
const MOST_ALIKE: int = 40
## With more than this many there, everybody breaks into fewer.
const CROWDED: int = 120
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
const SMOKE_INTERVAL: float = 0.07
## How far the wounds of building.gdshader cover a piece, and one that an explosion tore off.
const HARM: float = 0.5
const CHARRED: float = 1.0
## Where somebody is cut in two, as a share of the height.
const WAIST: float = 0.52
## What only comes loose from the dead, such as heads.
const DEAD_ONLY: float = 0.999


## A part of a type.
class Part:
	var arrays: Array = []
	## Where its middle is in the model, and how large it is.
	var middle: Vector3
	var reach: float = 0.0
	## The share of its health that somebody has lost when it falls off, or 0 if it doesn't.
	var loose: float = 0.0
	var drawn: MultiMesh = null
	## Shows drawn. Hidden while there is nothing, because the renderer looks at hundreds of them.
	var node: MultiMeshInstance3D = null
	## The piece in each place of drawn, or null.
	var held: Array[Piece] = []


## All parts of a type: as it is torn apart, and as it is cut in two.
class Cuts:
	var parts: Array[Part] = []
	var halves: Array[Part] = []


class Piece:
	var part: Part = null
	var place: int = 0
	var at: Vector3   # height included
	var velocity: Vector3
	var turn: Basis
	var axis: Vector3
	var spin: float = 0.0
	var size: float = 1.0
	var fluid: Color
	var pattern: float = 0.0
	var spills: bool = true
	## An explosion tore it off: it is black, and trails smoke.
	var is_charred: bool = false
	var has_landed: bool = false
	var drip_left: float = 0.0
	var lies_left: float = 0.0
	var is_resting: bool = false
	## Another one has its place now.
	var is_gone: bool = false


## How pieces are thrown.
class Throw:
	## What all of them get, and how fast they fly apart.
	var push: Vector3 = Vector3.ZERO
	var burst: float = 0.0
	var fluid: Color
	var spills: bool = true
	var is_charred: bool = false
	## How much longer than others they lie there.
	var lasts: float = 1.0


var shots: Shots = null
var fluids: Fluids = null

var _cuts: Dictionary = {}   # EntityData -> Cuts
## Those of whom parts fall off while they live.
var _shedders: Dictionary = {}   # EntityData -> true
var _pieces: Array[Piece] = []
var _tasks: PackedInt64Array = []


func _exit_tree() -> void:
	for task: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()
	# A piece and its part hold each other, and the game would crash as it closes.
	clear()


## Cut up a type, so that nothing has to wait for it when the first one dies. Again when its
## model has changed.
func prepare(data: EntityData, mesh: Mesh, material: Material, count: int) -> void:
	_take(data, material, _cut(mesh.surface_get_arrays(0), count), true)


## The same in the background, for whoever may come in the middle of a fight, and in crowds: their
## pieces throw no shadows. Until it is done they don't come apart.
func prepare_later(data: EntityData, mesh: Mesh, material: Material, count: int) -> void:
	var arrays := mesh.surface_get_arrays(0)
	_tasks.append(WorkerThreadPool.add_task(func() -> void:
		_take.call_deferred(data, material, _cut(arrays, count), false)))


func _take(data: EntityData, material: Material, cuts: Cuts, has_shadows: bool) -> void:
	for child: Node in get_children():
		if child.get_meta("type") == data:
			child.queue_free()
	if _cuts.has(data):
		var before: Cuts = _cuts[data]
		for part: Part in before.parts + before.halves:
			part.held.clear()
		_pieces = _pieces.filter(func(piece: Piece) -> bool:
			return not (before.parts.has(piece.part) or before.halves.has(piece.part)))
	_cuts[data] = cuts
	if cuts.parts.any(func(part: Part) -> bool: return part.loose > 0.0 and part.loose < DEAD_ONLY):
		_shedders[data] = true
	for part: Part in cuts.parts + cuts.halves:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES, part.arrays, [], {},
			Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		part.arrays = []
		part.held.resize(MOST_ALIKE)
		part.drawn = MultiMesh.new()
		part.drawn.transform_format = MultiMesh.TRANSFORM_3D
		part.drawn.use_custom_data = true
		part.drawn.mesh = mesh
		part.drawn.instance_count = MOST_ALIKE
		part.drawn.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.set_meta("type", data)
		node.multimesh = part.drawn
		node.visible = false
		part.node = node
		node.material_override = material
		if not has_shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var side := float(BuildGrid.GRID_SIZE)
		node.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(side, 40.0, side))
		add_child(node)


func is_ready_for(data: EntityData) -> bool:
	return _cuts.has(data)


## True if parts of it fall off while it lives. Asked for every hit.
func falls_apart(data: EntityData) -> bool:
	return _shedders.has(data)


## Throw the pieces of somebody. place is where its model is, size included. lost is the share of
## its health it had lost before, because what fell off then is gone. count is the most of them.
func scatter(
		data: EntityData, place: Transform3D, how: Throw, lost: float = 0.0,
		count: int = 1000) -> void:
	if not _cuts.has(data):
		return
	var parts: Array[Part] = (_cuts[data] as Cuts).parts.filter(func(part: Part) -> bool:
		return part.loose == 0.0 or part.loose > lost)
	if _pieces.size() > CROWDED:
		count = mini(count, ceili(parts.size() * 0.4))
	if count < parts.size():
		parts.shuffle()
		parts = parts.slice(0, count)
	_throw(data, parts, place, how)


## Throw what comes loose between two shares of the health lost. Returns how many pieces.
func shed(data: EntityData, place: Transform3D, how: Throw, from: float, to: float) -> int:
	if not _cuts.has(data):
		return 0
	var parts: Array[Part] = (_cuts[data] as Cuts).parts.filter(func(part: Part) -> bool:
		return part.loose > from and part.loose <= to)
	_throw(data, parts, place, how)
	return parts.size()


## Cut somebody in two. The upper half flies off, and the lower one drops where it stands.
func halve(data: EntityData, place: Transform3D, how: Throw) -> void:
	if not _cuts.has(data):
		return
	var halves := (_cuts[data] as Cuts).halves
	_throw(data, halves.slice(0, 1), place, how)
	var push := how.push
	how.push *= 0.15
	how.burst = 0.3
	_throw(data, halves.slice(1), place, how)
	how.push = push


func _throw(data: EntityData, parts: Array[Part], place: Transform3D, how: Throw) -> void:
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
		piece.velocity = (how.push + out * how.burst) * randf_range(0.6, 1.2) * ease
		piece.axis = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
		if not piece.axis.is_normalized():
			piece.axis = Vector3.RIGHT
		piece.spin = randf_range(4.0, 14.0) * ease
		piece.fluid = how.fluid
		piece.spills = how.spills
		piece.is_charred = how.is_charred
		piece.pattern = float(randi() % 7)
		piece.lies_left = randf_range(LIES.x, LIES.y) * how.lasts
		_place(piece)
		_pieces.append(piece)


## Give it a free place, or that of the one which has been there for longest.
func _place(piece: Piece) -> void:
	var held := piece.part.held
	piece.place = held.find(null)
	if piece.place < 0:
		var oldest := 0
		for i: int in range(1, held.size()):
			if held[i].lies_left < held[oldest].lies_left:
				oldest = i
		held[oldest].is_gone = true
		piece.place = oldest
	held[piece.place] = piece
	var drawn := piece.part.drawn
	drawn.visible_instance_count = maxi(drawn.visible_instance_count, piece.place + 1)
	piece.part.node.visible = true
	drawn.set_instance_custom_data(
		piece.place, Color(CHARRED if piece.is_charred else HARM, piece.pattern, 0.0, 0.0))
	_draw(piece)


func _draw(piece: Piece) -> void:
	piece.part.drawn.set_instance_transform(
		piece.place, Transform3D(piece.turn * piece.size, piece.at))


func _remove(piece: Piece) -> void:
	if piece.is_gone:
		return
	piece.is_gone = true
	var part := piece.part
	part.held[piece.place] = null
	part.drawn.set_instance_transform(
		piece.place, Transform3D(Basis.from_scale(Vector3.ZERO), piece.at))
	var shown := part.drawn.visible_instance_count
	while shown > 0 and part.held[shown - 1] == null:
		shown -= 1
	part.drawn.visible_instance_count = shown
	part.node.visible = shown > 0


func count_pieces() -> int:
	return _pieces.size()


func clear() -> void:
	for piece: Piece in _pieces:
		_remove(piece)
	_pieces.clear()


func update(delta: float) -> void:
	if _pieces.is_empty():
		return
	for i: int in range(_pieces.size() - MOST):
		_remove(_pieces[i])
	var is_any_gone := false
	for piece: Piece in _pieces:
		if not piece.is_gone:
			if not piece.is_resting:
				_fly(piece, delta)
				_draw(piece)
			else:
				piece.lies_left -= delta
				if piece.lies_left < -SINKS:
					_remove(piece)
				elif piece.lies_left < 0.0:
					piece.at.y -= SINK_SPEED * delta * maxf(piece.size, 1.0)
					_draw(piece)
		is_any_gone = is_any_gone or piece.is_gone
	if is_any_gone:
		_pieces = _pieces.filter(func(piece: Piece) -> bool: return not piece.is_gone)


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
	if (piece.spills or piece.is_charred) and not piece.has_landed:
		piece.drip_left -= delta
		if piece.drip_left <= 0.0 and piece.is_charred:
			piece.drip_left = SMOKE_INTERVAL
			shots.trail(piece.at, piece.part.reach * piece.size * 0.7)
		elif piece.drip_left <= 0.0:
			piece.drip_left = DRIP_INTERVAL
			fluids.drip(piece.at, piece.velocity * 0.3, piece.part.reach * piece.size * 0.35, piece.fluid)
	var lowest := Terrain.height_at(to) + piece.part.reach * piece.size * 0.4
	if piece.at.y > lowest or piece.velocity.y > 0.0:
		return
	piece.at.y = lowest
	if not piece.has_landed:
		piece.has_landed = true
		if piece.spills:
			fluids.mark(
				Vector3(to.x, 0.0, to.z), Vector3(piece.velocity.x, 0.0, piece.velocity.z).normalized(),
				piece.part.reach * piece.size * 0.7, piece.fluid)
	if absf(piece.velocity.y) < RESTS_BELOW:
		piece.is_resting = true
		return
	piece.velocity = Vector3(
		piece.velocity.x * SKID, -piece.velocity.y * BOUNCE, piece.velocity.z * SKID)
	piece.spin *= SKID


# ---------------------------------------------------------------------------
# Cutting up a model. It may run in the background, so it touches nothing else.
# ---------------------------------------------------------------------------

static func _cut(arrays: Array, count: int) -> Cuts:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		corners = arrays[Mesh.ARRAY_INDEX]
	else:
		corners = PackedInt32Array(range(points.size()))
	var tiles: Variant = arrays[Mesh.ARRAY_CUSTOM0]
	var width: int = tiles.size() / points.size() if tiles != null else 0
	var shells := _shells_of(points, corners)   # the shell of every triangle
	var sums: Dictionary = {}   # shell -> the sum of its corners, and how many
	var of_shell: Dictionary = {}   # shell -> its corners
	# When it comes loose, see building.gdshader -> the shells that do.
	var groups: Dictionary = {}
	var highest := 0.0
	for i: int in range(corners.size()):
		var shell := shells[i / 3]
		var point := points[corners[i]]
		if not sums.has(shell):
			sums[shell] = Vector4.ZERO
			of_shell[shell] = []
			var loose := 0.0 if width < 3 else snappedf(tiles[corners[i] * width + 2], 0.001)
			if not groups.has(loose):
				groups[loose] = []
			groups[loose].append(shell)
		sums[shell] += Vector4(point.x, point.y, point.z, 1.0)
		of_shell[shell].append(corners[i])
		highest = maxf(highest, point.y)
	var middles: Dictionary = {}
	for shell: int in sums:
		var sum: Vector4 = sums[shell]
		middles[shell] = Vector3(sum.x, sum.y, sum.z) / sum.w
	var result := Cuts.new()
	var upper := PackedInt32Array()
	var lower := PackedInt32Array()
	for loose: float in groups:
		if loose < 0.0:
			continue   # it only shows once something else is gone
		var spots: Array = groups[loose].map(func(shell: int) -> Vector3: return middles[shell])
		var seeds := _spread(spots, count if loose == 0.0 else clampi(spots.size() / 4, 1, 3))
		var kept: Array[PackedInt32Array] = []
		kept.resize(seeds.size())
		for shell: int in groups[loose]:
			var nearest := 0
			for i: int in range(seeds.size()):
				if seeds[i].distance_squared_to(middles[shell]) < seeds[nearest].distance_squared_to(
					middles[shell]
				):
					nearest = i
			var its := PackedInt32Array(of_shell[shell])
			kept[nearest].append_array(its)
			if middles[shell].y > highest * WAIST:
				upper.append_array(its)
			else:
				lower.append_array(its)
		for one: PackedInt32Array in kept:
			if not one.is_empty():
				result.parts.append(_part_of(arrays, one, width, loose))
	for half: PackedInt32Array in [upper, lower]:
		if not half.is_empty():
			result.halves.append(_part_of(arrays, half, width, 0.0))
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


static func _part_of(arrays: Array, corners: PackedInt32Array, width: int, loose: float) -> Part:
	var result := Part.new()
	result.loose = loose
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
	# The spot on the tile is the first two of its numbers, see building.gdshader.
	var tiles: Variant = arrays[Mesh.ARRAY_CUSTOM0]
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RG_FLOAT)
	for corner: int in corners:
		tool.set_normal(normals[corner])
		if uvs != null:
			tool.set_uv(uvs[corner])
		if uvs2 != null:
			tool.set_uv2(uvs2[corner])
		if colors != null:
			tool.set_color(colors[corner])
		tool.set_custom(0, Color.BLACK if tiles == null else Color(tiles[corner * width], tiles[corner * width + 1], 0.0))
		tool.add_vertex(points[corner] - result.middle)
	tool.index()
	if uvs != null:
		tool.generate_tangents()
	result.arrays = tool.commit_to_arrays()
	return result
