## SettlementField — draws the settlements that the player has found: their buildings, the
## square in the middle, the outline around them, and what is left when a building collapses. NativeBuildings runs them.
class_name SettlementField
extends Node3D

## Seconds that a building takes to sink into the ground.
const COLLAPSE_TIME: float = 1.4

# Set by main.gd before add_child.
var settlements: Array[Settlement] = []
var native_buildings: NativeBuildings = null
var civilization: Civilization = null
## Says what is on screen, because only that is drawn.
var camera_rig: CameraRig = null

## The square and outline of each, at y = 0 of the ground they stand on.
var _squares: Dictionary = {}   # Settlement -> Node3D
var _outlines: Dictionary = {}   # Settlement -> Node3D
var _models: Dictionary = {}   # NativeBuildingData -> PoseModel
## Those that are sinking: NativeBuilding -> seconds left.
var _falling: Dictionary = {}


func _ready() -> void:
	for settlement: Settlement in settlements:
		_squares[settlement] = _add_square(settlement.middle())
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
		_squares[settlement].visible = shows
		_outlines[settlement].visible = shows
	if not get_tree().paused:
		for building: NativeBuilding in _falling.keys():
			_falling[building] -= delta
			if _falling[building] <= 0.0:
				_falling.erase(building)
	_draw_buildings()


func _draw_buildings() -> void:
	var area := camera_rig.area_in_view(HordeManager.TALLEST, HordeManager.OFF_SCREEN)
	var shown: Array[NativeBuilding] = []
	for building: NativeBuilding in native_buildings.standing + _falling.keys():
		if building.settlement.is_revealed and area.has_point(
			Vector2(building.position.x, building.position.z)
		):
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


func _add_square(at: Vector3) -> Node3D:
	var model := civilization.square.instantiate() as Node3D
	model.position = at
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = BuildingLook.finished_material(civilization.color)
	add_child(model)
	return model


func _stand_on_ground() -> void:
	for square: Node3D in _squares.values():
		square.position = Terrain.lift(Vector3(square.position.x, 0.0, square.position.z))
