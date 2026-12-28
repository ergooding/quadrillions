## HordeUnit — lightweight data object, NOT a scene node.
## HordeManager owns an Array[HordeUnit] and drives all logic.
## Rendering is handled by one PoseModel per type.
class_name HordeUnit
extends FlowBody

## Unit FSM states.
enum State { MOVING, ATTACKING, DEAD }

## What a saved game has of it as it is. save adds who it fights and where it belongs.
const SAVED: Array[StringName] = [
	&"position", &"velocity", &"lane", &"spill", &"steady", &"run", &"heading", &"speed",
	&"hp", &"state", &"braced", &"lateral_offset", &"preferred_offset", &"wanted_offset",
	&"waited", &"is_of_assault", &"post", &"think_left", &"chase_left", &"keeps_in",
	&"stray_wait", &"is_affected", &"slowed_for", &"slowed_by", &"marked_for", &"marked_by",
	&"stunned_for", &"afraid_for", &"afraid_of", &"steady_for", &"corroded", &"floor_height",
	&"mend_left", &"walked", &"size", &"facing",
]

## Stats shared by every unit of this type.
var data: EnemyData = null

## Current hit-points.
var hp: float = 10.0

## Current FSM state.
var state: State = State.MOVING

## Building node this unit is currently attacking (null if none).
var attack_target: Node3D = null

## The player's unit it is fighting, or null. Takes precedence over attack_target.
var unit_target: PlayerUnit = null

## What it fights with.
var weapon: Weapon = null

## Set while an explosion throws it. It does nothing else then.
var flight: Flight = null
## Seconds in which it can't be thrown again.
var braced: float = 0.0

## Per-unit lateral offset so units don't march single-file.
## This is where the unit is drawn relative to position. It moves between
## preferred_offset and nothing, so units close up to fit between buildings.
var lateral_offset: Vector3 = Vector3.ZERO

## The offset used where there is room. Set once on spawn.
var preferred_offset: Vector3 = Vector3.ZERO

## The offset it is moving to. Looked up again every now and then.
var wanted_offset: Vector3 = Vector3.ZERO

## Seconds since it last moved, because in a large horde they take turns; see HordeManager.
var waited: float = 0.0

## It came with the final assault, or from one that did.
var is_of_assault: bool = false

## Where it lives, if it isn't part of a wave, or null. It only leaves to chase the player; see Territories.
var territory: Territory = null
## Where it stands guard there, how it walks, and seconds until it looks around again.
var post: Vector3 = Vector3.ZERO
var mover: Mover = null
var think_left: float = 0.0
## Seconds until it gives up chasing, or 0 if it doesn't.
var chase_left: float = 0.0
## It goes no further than the edge of its territory.
var keeps_in: bool = false

## The unit that it left its wave's way for, or null, and seconds until it may do so again. See
## Holding.
var goes_for: PlayerUnit = null
var stray_wait: float = 0.0

## Under the effect of something that hit it. See HitEffect. Seconds left of each, how strong it
## is, and until it can be stunned or frightened again.
var is_affected: bool = false
var slowed_for: float = 0.0
var slowed_by: float = 0.0
var marked_for: float = 0.0
var marked_by: float = 0.0
var stunned_for: float = 0.0
var afraid_for: float = 0.0
var afraid_of: Vector3 = Vector3.ZERO
var steady_for: float = 0.0
## The share of its armor that is gone.
var corroded: float = 0.0

## False while the player can't see it. See Vision.
var is_seen: bool = true

## The height it is drawn at.
var floor_height: float = 0.0

## Seconds until it heals those around it again, if it does that.
var mend_left: float = 0.0

## How far it has walked, for its steps, and the pose it is drawn in.
var walked: float = 0.0
var pose: int = 0

## How much larger than others of its type it is. It is only a look.
var size: float = 1.0

## Facing direction used for multimesh transform basis.
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)


## Where it is drawn on the ground.
func drawn_position() -> Vector3:
	var result := position + lateral_offset
	result.y = 0.0
	return result


## The spot of it that somebody at another spot can hit.
func spot_towards(_from: Vector3) -> Vector3:
	return drawn_position()


## Take on what a hit does. What throws it or makes it run is up to HordeManager.
func suffer(effect: HitEffect, from: Vector3) -> void:
	corroded = minf(corroded + effect.corrodes, 1.0)
	if effect.marks > 0.0:
		marked_for = effect.mark_time
		marked_by = effect.marks
	if effect.slows > 0.0 and (slowed_for <= 0.0 or effect.slows >= slowed_by):
		slowed_for = effect.slow_time
		slowed_by = effect.slows
	if steady_for <= 0.0 and not is_building():
		if effect.stuns > 0.0 and data.weight >= effect.stuns_from:
			stunned_for = effect.stuns
			steady_for = effect.stuns + HitEffect.SHAKES_OFF
		elif effect.frightens > 0.0 and data.weight <= effect.frightens_to:
			afraid_for = effect.frightens
			afraid_of = from
			steady_for = effect.frightens + HitEffect.SHAKES_OFF
	is_affected = true


## Time goes on. Returns how much of it is left for what it does itself.
func recover(delta: float) -> float:
	slowed_for = maxf(slowed_for - delta, 0.0)
	marked_for = maxf(marked_for - delta, 0.0)
	stunned_for = maxf(stunned_for - delta, 0.0)
	afraid_for = maxf(afraid_for - delta, 0.0)
	steady_for = maxf(steady_for - delta, 0.0)
	is_affected = slowed_for + marked_for + stunned_for + afraid_for + steady_for > 0.0
	return delta * pace()


## The share of its speed that is left.
func pace() -> float:
	if stunned_for > 0.0:
		return 0.0
	return 1.0 - slowed_by if slowed_for > 0.0 else 1.0


## True if it stands still for good. See NativeBuilding.
func is_building() -> bool:
	return false


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save(links: SaveLinks) -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result["attack_target"] = links.number_of(attack_target)
	result["unit_target"] = links.number_of(unit_target)
	# Paths aren't saved, so one that goes for a unit looks around for it again at once.
	if goes_for != null:
		result[&"stray_wait"] = 0.0
	result["weapon"] = weapon.save(links) if weapon != null else {}
	result["flight"] = Flight.save(flight)
	return result


## Take on what was saved. Everybody it may name has to be there already. Where it is going it
## works out again.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	SaveLinks.put(self, SAVED, saved)
	attack_target = links.building(saved["attack_target"])
	unit_target = links.unit(saved["unit_target"])
	if weapon != null:
		weapon.restore(saved["weapon"], links)
	flight = Flight.restore(saved["flight"])
	if mover != null:
		mover.speed = speed
		mover.facing = facing
