## Push — how hard an explosion or a sweeping blow throws whatever is around it. A setting of
## AttackAbility and BurstAbility. HordeManager.push throws natives with it and
## UnitManager.push the player's units; HordeManager.explode does both and draws it. How each
## of them flies is up to Flight.
class_name Push
extends Resource

## Speed away from the middle and upwards of something with a weight of 1 right beside it, in
## world units per second.
@export var speed: float = 7.0
@export var lift: float = 8.0

## How far it reaches, in world units. At the edge only EDGE of it is left.
@export var radius: float = 4.0

## How wide it is, in degrees. 360 is an explosion. Less is a blow that sweeps to the front of
## whoever strikes, and doesn't move what is beside or behind them.
@export_range(0.0, 360.0) var arc: float = 360.0

const EDGE: float = 0.35
## Light things don't fly faster than this many times what one with a weight of 1 does.
const MOST: float = 1.4
## Whatever would be slower than this stays on its feet.
const LEAST_SPEED: float = 2.0


## What something at a spot is thrown with, or zero if it stays where it is. facing only
## matters for a sweep.
func velocity_at(from: Vector3, spot: Vector3, weight: float, facing: Vector3 = Vector3.ZERO) -> Vector3:
	var out := spot - from
	out.y = 0.0
	var distance := out.length()
	if distance > radius:
		return Vector3.ZERO
	if arc < 360.0 and distance > 0.01 and out.angle_to(facing) > deg_to_rad(arc * 0.5):
		return Vector3.ZERO
	# Who is right in the middle goes any way.
	var way := out / distance if distance > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var force := lerpf(1.0, EDGE, distance / radius) * minf(1.0 / weight, MOST)
	if maxf(speed, lift) * force < LEAST_SPEED:
		return Vector3.ZERO
	# Nobody flies quite like the one beside them.
	return way.rotated(Vector3.UP, randf_range(-0.25, 0.25)) * speed * force * randf_range(0.8, 1.2) + (
		Vector3.UP * lift * force * randf_range(0.8, 1.2))
