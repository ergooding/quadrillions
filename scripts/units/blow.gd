## Blow — the last hit on a unit, which says how it dies. Whoever hurts a unit passes one to
## UnitManager.damage. It changes nothing but the look.
class_name Blow
extends RefCounted

enum Cause { HIT, BLAST, FIRE }

var cause: Cause = Cause.HIT
## Where it was hit towards, along the ground, or nothing.
var way: Vector3 = Vector3.ZERO
## Which share of the full health of one member it took. UnitManager works it out.
var force: float = 0.0


func _init(p_cause: Cause = Cause.HIT, p_way: Vector3 = Vector3.ZERO) -> void:
	cause = p_cause
	way = Vector3(p_way.x, 0.0, p_way.z).normalized()
