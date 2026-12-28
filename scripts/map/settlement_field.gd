## SettlementField — draws the settlements that the player has found: their buildings, fires, the
## outline around them, and what is left when a building collapses. NativeBuildings runs them.
class_name SettlementField
extends Node3D

const CAMPFIRE: String = "res://resources/scenery/campfire.tres"
## Seconds that a building takes to sink into the ground.
const COLLAPSE_TIME: float = 1.4

# Set by main.gd before add_child.
var settlements: Array[Settlement] = []
var native_buildings: NativeBuildings = null

## The fire and outline of each, at y = 0 of the ground they stand on.
var _fires: Dictionary = {}   # Settlement -> Node3D
var _outlines: Dictionary = {}   # Settlement -> Node3D
var _models: Dictionary = {}   # NativeBuildingData -> PoseModel
## Those that are sinking: NativeBuilding -> seconds left.
var _falling: Dictionary = {}


func _ready() -> void:
	var materials: Dictionary = {}   # SceneryPart -> Material
	var fire := load(CAMPFIRE) as SceneryData
	for part: SceneryPart in fire.parts:
		materials[part] = part.make_material()
	for settlement: Settlement in settlements:
		_fires[settlement] = _add_fire(settlement.middle(), fire, materials)
		var outline := Selection.make_outline(settlement.area.size, Selection.ENEMY_COLOR)
		outline.position = settlement.middle()
		add_child(outline)
		_outlines[settlement] = outline
	for building: NativeBuilding in native_buildings.standing:
		if not _models.has(building.data):
			_models[building.data] = PoseModel.new(building.data)
			add_child(_models[building.data])
	native_buildings.destroyed.connect(func(building: NativeBuilding) -> void:
		_falling[building] = COLLAPSE_TIME)
	_stand_on_ground()
	# Buildings close by shape the ground.
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _stand_on_ground())


func _process(delta: float) -> void:
	for settlement: Settlement in settlements:
		var shows := settlement.is_revealed and not settlement.is_destroyed
		_fires[settlement].visible = shows
		_outlines[settlement].visible = shows
	if not get_tree().paused:
		for building: NativeBuilding in _falling.keys():
			_falling[building] -= delta
			if _falling[building] <= 0.0:
				_falling.erase(building)
	_draw_buildings()


func _draw_buildings() -> void:
	var shown: Array[NativeBuilding] = []
	for building: NativeBuilding in native_buildings.standing + _falling.keys():
		if building.settlement.is_revealed:
			shown.append(building)
	for model: PoseModel in _models.values():
		model.begin()
	for building: NativeBuilding in shown:
		var model: PoseModel = _models[building.data]
		model.counts[model.pose_of("idle", 0.0)] += 1
	for model: PoseModel in _models.values():
		model.make_room()
	for building: NativeBuilding in shown:
		var model: PoseModel = _models[building.data]
		var at := Terrain.lift(building.position)
		var sunk: float = 1.0 - _falling.get(building, COLLAPSE_TIME) / COLLAPSE_TIME
		at.y -= sunk * sunk * building.data.height * 1.1
		model.put(
			model.pose_of("idle", 0.0), at.x, at.y, at.z, building.facing, building.size,
			clampf(1.0 - building.hp / building.data.max_health, 0.0, 1.0), building.lane)
	for model: PoseModel in _models.values():
		model.finish()


func _add_fire(at: Vector3, type: SceneryData, materials: Dictionary) -> Node3D:
	var fire := Node3D.new()
	fire.position = at
	for part: SceneryPart in type.parts:
		var node := MeshInstance3D.new()
		node.mesh = part.get_mesh()
		node.material_override = materials[part]
		node.position.y = part.middle
		fire.add_child(node)
	add_child(fire)
	return fire


func _stand_on_ground() -> void:
	for fire: Node3D in _fires.values():
		fire.position = Terrain.lift(Vector3(fire.position.x, 0.0, fire.position.z))
