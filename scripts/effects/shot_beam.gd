## ShotBeam — a thin beam from a shooter to what it hit, shown for a moment. Both are
## given on flat ground; see Terrain.
class_name ShotBeam
extends MeshInstance3D

const HALF_THICKNESS: float = 0.04
const LIFETIME: float = 0.08


static func fire(parent: Node3D, from: Vector3, to: Vector3, color: Color, rise: float = 0.5) -> void:
	from = Terrain.lift(from) + Vector3(0.0, rise, 0.0)
	to = Terrain.lift(to) + Vector3(0.0, 0.5, 0.0)
	var offset := to - from
	if offset.length() < 0.001:
		return
	var box := BoxMesh.new()
	box.size = Vector3(HALF_THICKNESS * 2.0, HALF_THICKNESS * 2.0, offset.length())
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var beam := ShotBeam.new()
	beam.mesh = box
	beam.material_override = material
	beam.transform = Transform3D(
		Basis.looking_at(offset), (from + to) * 0.5
	)
	parent.add_child(beam)
	var tween := beam.create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_callback(beam.queue_free)
