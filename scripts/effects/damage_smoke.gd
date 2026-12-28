## DamageSmoke — smoke that rises from a badly damaged building, in solid puffs with hard edges.
## No flames, because fire is something that spreads in this game. BuildingLook adds it.
class_name DamageSmoke
extends GPUParticles3D

const PUFFS_PER_CELL: int = 34
const LIFE: float = 2.4
const LIGHT_SMOKE := Color(0.36, 0.35, 0.34)
const DARK_SMOKE := Color(0.15, 0.14, 0.135)

static var _puff: SphereMesh = null


## Out of a building of this size, in world units.
func _init(size: Vector3) -> void:
	name = "Smoke"
	if _puff == null:
		_puff = SphereMesh.new()
		_puff.radius = 0.12
		_puff.height = 0.24
		_puff.radial_segments = 6
		_puff.rings = 3
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		# Lit in one hard step, like everything else.
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		material.roughness = 0.1
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_puff.material = material
	draw_pass_1 = _puff
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	amount = maxi(int(PUFFS_PER_CELL * sqrt(size.x * size.z)), 4)
	lifetime = LIFE
	position.y = size.y * 0.7
	visibility_aabb = AABB(
		Vector3(-size.x, -size.y, -size.z), Vector3(size.x * 2.0, size.y + 6.0, size.z * 2.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(size.x * 0.13, size.y * 0.1, size.z * 0.13)
	process.direction = Vector3.UP
	process.spread = 9.0
	process.gravity = Vector3(0.25, 0.2, 0.1)
	process.initial_velocity_min = 0.7
	process.initial_velocity_max = 1.1
	process.angle_max = 180.0
	process.scale_min = 0.45
	process.scale_max = 1.4
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.25))
	growth.add_point(Vector2(0.45, 1.0))
	growth.add_point(Vector2(1.0, 0.0))
	var over_life := CurveTexture.new()
	over_life.curve = growth
	process.scale_curve = over_life
	process_material = process


## The worse the building is off, from 0 to 1, the more and the darker.
func show_harm(harm: float) -> void:
	amount_ratio = lerpf(0.35, 1.0, harm)
	(process_material as ParticleProcessMaterial).color = LIGHT_SMOKE.lerp(DARK_SMOKE, harm)
