## SettlementField — draws the huts and fires of the native settlements. They are only
## scenery to enemies, who walk between and through them.
class_name SettlementField
extends Node3D

const HUT: SceneryData = preload("res://resources/scenery/hut.tres")
const CAMPFIRE: SceneryData = preload("res://resources/scenery/campfire.tres")

## Set by main.gd before add_child.
var settlements: Array[Settlement] = []

## One node per hut and fire, at y = 0 of the ground they stand on.
var _pieces: Array[Node3D] = []


func _ready() -> void:
	var materials: Dictionary = {}   # SceneryPart -> Material
	for type: SceneryData in [HUT, CAMPFIRE]:
		for part: SceneryPart in type.parts:
			materials[part] = part.make_material()
	for settlement: Settlement in settlements:
		_add_piece(settlement.center(), CAMPFIRE, materials)
		for at: Vector2 in settlement.huts:
			var piece := _add_piece(at, HUT, materials)
			# Vary each one, but the same way every time.
			piece.rotation.y = fmod(at.x * 7.0 + at.y * 13.0, TAU)
			piece.scale = Vector3.ONE * (0.85 + fmod(at.x * 3.0 + at.y, 1.0) * 0.35)
	_stand_on_ground()
	# Buildings close by shape the ground.
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _stand_on_ground())


func _add_piece(at: Vector2, type: SceneryData, materials: Dictionary) -> Node3D:
	var piece := Node3D.new()
	piece.position = Vector3(at.x, 0.0, at.y)
	for part: SceneryPart in type.parts:
		var node := MeshInstance3D.new()
		node.mesh = part.get_mesh()
		node.material_override = materials[part]
		node.position.y = part.middle
		piece.add_child(node)
	add_child(piece)
	_pieces.append(piece)
	return piece


func _stand_on_ground() -> void:
	for piece: Node3D in _pieces:
		piece.position = Terrain.lift(Vector3(piece.position.x, 0.0, piece.position.z))
