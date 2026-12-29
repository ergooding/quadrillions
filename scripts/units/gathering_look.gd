## GatheringLook — shows what gatherers carry, and which deposits belong to the selected
## buildings or would go to the one that is being placed. Created by main.gd.
class_name GatheringLook
extends Node3D

## Colors of what they carry.
const COLORS: Dictionary = {
	Economy.STONE: Color(0.66, 0.68, 0.74),
	Economy.TIMBER: Color(0.60, 0.38, 0.18),
}
## Size of a load next to the height of who carries it, and how far up and behind it is.
const SIZE: float = 0.4
const UP: float = 0.85
const BEHIND: float = 0.3

# Set by main.gd before add_child.
var gathering: Gathering = null
var selection: Selection = null
var placer: BuildingPlacer = null

var _loads: MultiMesh = null
var _marks: Array[Node3D] = []


func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(1.2, 0.75, 0.8)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	box.material = material
	_loads = MultiMesh.new()
	_loads.transform_format = MultiMesh.TRANSFORM_3D
	_loads.use_colors = true
	_loads.mesh = box
	_loads.instance_count = UnitManager.MAX_UNITS
	_loads.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _loads
	node.custom_aabb = AABB(Vector3.ZERO, Vector3(BuildGrid.GRID_SIZE, 50.0, BuildGrid.GRID_SIZE))
	add_child(node)


func _process(_delta: float) -> void:
	_draw_loads()
	_mark(_cells_to_mark())


func _draw_loads() -> void:
	var count := 0
	var loads := gathering.loads()
	for unit: PlayerUnit in loads:
		if not unit.is_alive() or unit.flight != null or count >= _loads.instance_count:
			continue
		var ahead := unit.mover.facing
		var basis := Basis(Vector3(ahead.z, 0.0, -ahead.x), Vector3.UP, ahead)
		var at := unit.shown_at(unit.position) + (Vector3.UP * UP - ahead * BEHIND) * unit.data.height
		_loads.set_instance_transform(
			count, Transform3D(basis.scaled(Vector3.ONE * SIZE * unit.data.height), at))
		_loads.set_instance_color(count, COLORS.get(loads[unit].keys()[0], Color.WHITE))
		count += 1
	_loads.visible_instance_count = count


func _cells_to_mark() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if placer.is_placing():
		if not placer.plan.is_empty():
			var planned := placer.plan.back() as PlannedBuilding
			if ExtractAbility.of(planned.data) != null:
				var patch := gathering.first_patch(planned.data, planned.footprint())
				if patch != null:
					result.append(patch.cell)
		return result
	for building: Node3D in selection.buildings:
		result.append_array(gathering.cells_of(building))
	return result


func _mark(cells: Array[Vector2i]) -> void:
	while _marks.size() < cells.size():
		var mark := Selection.make_outline(Vector2.ONE * 0.8, Selection.RANGE_COLOR)
		add_child(mark)
		_marks.append(mark)
	for i: int in range(_marks.size()):
		_marks[i].visible = i < cells.size()
		if i < cells.size():
			_marks[i].position = BuildGrid.cell_to_world_center(cells[i], Vector2i.ONE)
