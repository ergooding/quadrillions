## RangeOutline — a line on the ground around everything an attack can hit. It bulges
## out over lower ground, where shots reach further. An attack that weakens with the distance gets
## a second, fainter line inside, around where it does all of its damage.
##
## Add it to a marker that stays at y = 0 above the attacker, and call show_reach
## whenever the attacker or the ground may have changed.
class_name RangeOutline
extends MeshInstance3D

const HALF_THICKNESS: float = 0.05
## Distance between the spots that are checked, in world units.
const STEP: float = 0.5
## A walking attacker gets a new outline after moving this far.
const REDRAW_DISTANCE: float = 0.25
## How strong the line inside is, as a share of the other.
const INNER_ALPHA: float = 0.6

var _attack: AttackAbility = null
var _inner: RangeOutline = null
var _drawn_at: Vector3 = Vector3.INF
var _drawn_height: float = 0.0


func _init(attack: AttackAbility, color: Color) -> void:
	_attack = attack
	material_override = Terrain.marker_material(color)
	extra_cull_margin = 20.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = Selection.MARKER_HEIGHT
	if attack.weakens():
		var near: AttackAbility = attack.duplicate()
		near.reach = attack.full_reach
		near.full_reach = 0.0
		_inner = RangeOutline.new(near, Color(color, color.a * INNER_ALPHA))
		_inner.position.y = 0.0
		add_child(_inner)


## Draw the reach from a spot at a height, over the ground as it is shown, which
## includes planned buildings.
func show_reach(from: Vector3, height: float, ground_changed: bool = false) -> void:
	if (
		not ground_changed and from.distance_to(_drawn_at) < REDRAW_DISTANCE
		and absf(height - _drawn_height) < 0.05
	):
		return
	if _inner != null:
		_inner.show_reach(from, height, true)
	_drawn_at = from
	_drawn_height = height
	var half := ceili(_attack.longest_reach(height) / STEP) + 1
	var side := half * 2 + 1
	# How much reach is left over at every spot; the outline is where that is 0.
	var spare := PackedFloat32Array()
	spare.resize(side * side)
	for y: int in range(side):
		for x: int in range(side):
			var offset := Vector3(x - half, 0.0, y - half) * STEP
			spare[y * side + x] = _attack.spare_reach(
				from, height, from + offset, Terrain.height_at(from + offset)
			)

	var vertices := PackedVector3Array()
	for y: int in range(side - 1):
		for x: int in range(side - 1):
			var i := y * side + x
			var a := spare[i]
			var b := spare[i + 1]
			var c := spare[i + side + 1]
			var d := spare[i + side]
			var inside := int(a > 0.0) + int(b > 0.0) + int(c > 0.0) + int(d > 0.0)
			if inside == 0 or inside == 4:
				continue
			# Where the outline crosses the sides of this square, going around it.
			var corner := Vector2(x - half, y - half)
			var crossings := PackedVector2Array()
			if (a > 0.0) != (b > 0.0):
				crossings.append((corner + Vector2(a / (a - b), 0.0)) * STEP)
			if (b > 0.0) != (c > 0.0):
				crossings.append((corner + Vector2(1.0, b / (b - c))) * STEP)
			if (c > 0.0) != (d > 0.0):
				crossings.append((corner + Vector2(d / (d - c), 1.0)) * STEP)
			if (d > 0.0) != (a > 0.0):
				crossings.append((corner + Vector2(0.0, a / (a - d))) * STEP)
			for j: int in range(0, crossings.size(), 2):
				_add_line(vertices, crossings[j], crossings[j + 1])

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var outline := ArrayMesh.new()
	outline.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = outline


static func _add_line(vertices: PackedVector3Array, from: Vector2, to: Vector2) -> void:
	var along := (to - from).normalized() * HALF_THICKNESS
	# A little longer at both ends, so that lines at an angle leave no gap.
	from -= along * 0.5
	to += along * 0.5
	var across := along.orthogonal()
	for corner: Vector2 in [
		from - across, from + across, to + across, from - across, to + across, to - across,
	]:
		vertices.append(Vector3(corner.x, 0.0, corner.y))
