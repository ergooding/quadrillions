## GulletLook — moves what the movement "fire" can't know about a tower that is a torso with a barrel
## for a neck, the Mortar. "fire" has the shot and the whole loading: the hoist, the bow, the gulps and
## the jaws. This leans the torso for the distance, makes the neck longer with every level of range, lets
## the round travel all of it, and bulges the neck wherever the round is. Looks only; BuildingLook
## has one if its model has these parts:
##
##   lean                   on the turret: bends forward and back at the hips, and to no side
##   torso                  on that, moved by "fire"
##   round                  on the torso: the round, from when it is in the chest until it is fired
##   ring_1 ...             on the torso: the pieces of the neck, from below
##   range_1_ring, range_1  the piece that comes with a level of range, and what sits on it
##   lift                   on the torso: holds the head, and goes up as the neck gets longer
class_name GulletLook
extends RefCounted

## How high a piece of the neck is, and where the neck begins. The same as RING and THROAT in
## art/defenses.py.
const RING: float = 0.11
const THROAT: float = 0.63
const GROW_SPEED: float = 0.3           # units per second

## It leans this far back for the closest target and as far forward for the furthest, in radians, on top
## of how it stands. Between these distances, in units.
const LEAN_REACH: float = 0.10
const LEAN_FROM: float = 4.5
const LEAN_TO: float = 18.0
## It breathes: how far that moves it, and how many seconds it takes.
const BREATH: float = 0.012
const BREATH_TIME: float = 3.4

## How much wider a piece gets around the round, how far the thick part of the round reaches down and
## up from its middle, and over which distance the neck gets narrow again.
const BULGE: float = 0.26
const ROUND_BELOW: float = 0.14
const ROUND_ABOVE: float = 0.14
const TAPER: float = 0.13

var _lean: Node3D = null
var _lift: Node3D = null
var _round: Node3D = null
var _rings: Array[Node3D] = []          # all of them, from below
var _grown: Array[Node3D] = []          # those that come with range, by level, from 0
var _on_them: Array[Node3D] = []        # what sits on those

var _head: float = 0.0                  # how high the head is without upgrades
var _rise: float = 0.0                  # how much longer the neck is, now and in the end
var _wanted_rise: float = 0.0
var _round_at := Vector3.ZERO           # where "fire" has the round, and where this put it
var _round_put := Vector3.INF
var _leans: float = 0.0
var _clock: float = randf() * BREATH_TIME


## For a model with such a neck, or null.
static func of(model: Node3D) -> GulletLook:
	var lean := model.get_node_or_null("turret/lean") as Node3D
	if lean == null or not lean.has_node("torso/round"):
		return null
	var result := GulletLook.new()
	var torso := lean.get_node("torso")
	result._lean = lean
	result._lift = torso.get_node("lift")
	result._round = torso.get_node("round")
	result._head = result._lift.position.y
	while torso.has_node("ring_%d" % (result._rings.size() + 1)):
		result._rings.append(torso.get_node("ring_%d" % (result._rings.size() + 1)))
	while torso.has_node("range_%d_ring" % (result._grown.size() + 1)):
		var level := result._grown.size() + 1
		result._grown.append(torso.get_node("range_%d_ring" % level))
		result._on_them.append(torso.get_node("range_%d" % level))
	result._rings.append_array(result._grown)
	result._place()
	return result


## Its neck is a piece longer with every level of range. at_once is for one that isn't seen changing.
func show_level(reach: int, at_once: bool) -> void:
	_wanted_rise = mini(reach, _grown.size()) * RING
	if at_once:
		_rise = _wanted_rise
		_place()


## Lean for a target at a spot in the world. At once, so that the round comes out of the mouth.
func shoot_at(spot: Vector3) -> void:
	var way := spot - _lean.global_position
	_leans = remap(
		clampf(Vector2(way.x, way.z).length(), LEAN_FROM, LEAN_TO), LEAN_FROM, LEAN_TO, -LEAN_REACH, LEAN_REACH)
	_place()


## After the movements of the model, because the round goes on from where they have it.
func update(delta: float) -> void:
	_clock += delta
	_rise = move_toward(_rise, _wanted_rise, GROW_SPEED * delta)
	_place()


func _place() -> void:
	_lean.rotation.x = _leans + sin(_clock * TAU / BREATH_TIME) * BREATH
	_lift.position.y = _head + _rise
	# The neck is longer than "fire" thinks, so the round goes up faster in it.
	if not _round.position.is_equal_approx(_round_put):
		_round_at = _round.position
	_round_put = _round_at + Vector3.UP * _rise * clampf(inverse_lerp(THROAT, _head, _round_at.y), 0.0, 1.0)
	_round.position = _round_put
	for i: int in range(_grown.size()):
		var long := clampf(_rise / RING - i, 0.01, 1.0)
		_grown[i].scale.y = long
		_on_them[i].scale = Vector3.ONE * long
	var is_there := _round.scale.x > 0.5
	for ring: Node3D in _rings:
		var middle := ring.position.y + RING * 0.5
		var off := maxf(_round_put.y - ROUND_BELOW - middle, middle - _round_put.y - ROUND_ABOVE)
		var wide := 1.0 + (BULGE * (1.0 - smoothstep(0.0, TAPER, off)) if is_there else 0.0)
		ring.scale.x = wide
		ring.scale.z = wide
