## BurstRing — a ring on the ground that widens and disappears, where something went off.
class_name BurstRing
extends Node3D

const TIME: float = 0.3
## No more are drawn while this many are shown.
const MOST: int = 60

static var _shown: int = 0


static func fire(parent: Node3D, at: Vector3, radius: float, color: Color) -> void:
	if _shown >= MOST:
		return
	_shown += 1
	var ring := Selection.make_ring(1.0, 0.14, color)
	ring.position = Vector3(at.x, 0.0, at.z)
	ring.scale = Vector3(0.2, 1.0, 0.2)
	ring.tree_exited.connect(func() -> void: _shown -= 1)
	parent.add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(radius, 1.0, radius), TIME)
	tween.tween_callback(ring.queue_free)
