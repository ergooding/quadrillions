## SettlementField — draws the huts and fires of the native settlements. They are only
## scenery to zombies, who walk between and through them.
class_name SettlementField
extends Node3D

const HUT_COLOR := Color(0.52, 0.36, 0.24)
const TIP_COLOR := Color(0.86, 0.80, 0.66)
const FIRE_COLOR := Color(1.0, 0.45, 0.12)
const STONE_COLOR := Color(0.32, 0.30, 0.30)

## Set by main.gd before add_child.
var settlements: Array[Settlement] = []

## One node per hut and fire, at y = 0 of the ground they stand on.
var _pieces: Array[Node3D] = []


func _ready() -> void:
	var hut := SphereMesh.new()
	hut.radius = 0.85
	hut.height = 1.5
	hut.radial_segments = 7
	hut.rings = 4
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.16
	tip.height = 0.7
	tip.radial_segments = 5
	var ring := CylinderMesh.new()
	ring.top_radius = 0.55
	ring.bottom_radius = 0.65
	ring.height = 0.25
	ring.radial_segments = 8
	var flame := CylinderMesh.new()
	flame.top_radius = 0.0
	flame.bottom_radius = 0.32
	flame.height = 0.9
	flame.radial_segments = 5
	var hut_material := _material(HUT_COLOR)
	var tip_material := _material(TIP_COLOR)
	var stone_material := _material(STONE_COLOR)
	var fire_material := _material(FIRE_COLOR)
	fire_material.emission_enabled = true
	fire_material.emission = FIRE_COLOR
	for settlement: Settlement in settlements:
		var fire := _add_piece(settlement.center())
		_add_mesh(fire, ring, stone_material, 0.05)
		_add_mesh(fire, flame, fire_material, 0.55)
		for at: Vector2 in settlement.huts:
			var piece := _add_piece(at)
			# Vary each one, but the same way every time.
			piece.rotation.y = fmod(at.x * 7.0 + at.y * 13.0, TAU)
			piece.scale = Vector3.ONE * (0.85 + fmod(at.x * 3.0 + at.y, 1.0) * 0.35)
			_add_mesh(piece, hut, hut_material, 0.3)
			_add_mesh(piece, tip, tip_material, 1.3)
	_stand_on_ground()
	# Buildings close by shape the ground.
	Terrain.reshaped.connect(func(_area: Rect2i) -> void: _stand_on_ground())


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


func _add_piece(at: Vector2) -> Node3D:
	var piece := Node3D.new()
	piece.position = Vector3(at.x, 0.0, at.y)
	add_child(piece)
	_pieces.append(piece)
	return piece


func _add_mesh(piece: Node3D, mesh: Mesh, material: Material, height: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position.y = height
	piece.add_child(node)


func _stand_on_ground() -> void:
	for piece: Node3D in _pieces:
		piece.position = Terrain.lift(Vector3(piece.position.x, 0.0, piece.position.z))
