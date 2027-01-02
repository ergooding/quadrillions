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
	&"waited", &"post", &"think_left", &"chase_left", &"keeps_in",
	&"stray_wait", &"is_affected", &"slowed_for", &"slowed_by", &"marked_for", &"marked_by",
	&"stunned_for", &"afraid_for", &"afraid_of", &"steady_for", &"corroded", &"floor_height",
	&"poison_left", &"poison_rate", &"stung_for", &"stung_by",
	&"mend_left", &"walked", &"size", &"facing", &"backed",
	&"trodden", &"trod_at", &"loot_strength",
]

## How strong the wave is that it came with, which says how much of its loot it gives, see
## HordeManager.loot_share. 0 for one that didn't come with a wave.
var loot_strength: float = 0.0

## Stats shared by every unit of this type.
var data: EnemyData = null:
	set(value):
		data = value
		radius = value.radius
		stride = value.stride
		most_hp = value.max_health
		is_mender = value.mends
		is_shooter = value.shoots
		is_shielder = value.shields
		is_splat = value.splats
		is_house = is_building()
		is_living = value.is_living
		is_heavy = value.is_heavy
		reach = value.unit_reach
		front = value.front
		arm_length = value.arm_length
		var armor := ArmorAbility.of(value)
		crowds = 1.0 / maxi(armor.shares if armor != null else 1, 1)

# In SwarmBody, so that C++ can work with them for thousands at once:
#
# hp, state         its health, and what it does, as a State
# braced            seconds in which it can't be thrown again
# lateral_offset    where it is drawn relative to position, so that they don't march in single
#                   file. It moves between preferred_offset and nothing, so that they close up to
#                   fit between buildings
# preferred_offset  the offset used where there is room. Set once on spawn
# waited            seconds since it last moved, because in a large horde they take turns; see
#                   HordeManager
# stray_wait        seconds until it may leave the way of its wave again. See Holding
# is_affected       under the effect of something that hit it. See HitEffect. What that is, is
#                   counted down there too, by recover: seconds left of being slowed, marked,
#                   stunned and afraid, how strong the first two are (slowed_by, marked_by), and
#                   until it can be stunned or frightened again (steady_for)
# poison_left, poison_rate  the damage that poison still does to it, and how much per second
# stung_for, stung_by  seconds left of poison that doesn't add up, and its damage per second
# poison_dealt      what both did since HordeManager last told the recorder
# is_seen           false while the player can't see it. See Vision
# floor_height      the height it is drawn at
# walked, pose      how far it has walked, for its steps, and the pose it is drawn in
# size              how much larger than others of its type it is. It is only a look
# facing            which way it faces
# kind              the number of its type, from HordeManager
# crowds            the share of a cell that it fills where it stands. See Swarm.settle
# foe_at, foe_cell  where the unit is that it fights, or a cell of the building
# has_no_room       it waits behind others until it can get at whom it attacks
# backed            how far behind where it stands it is shown, so that a large one keeps its
#                   distance from what it attacks. See EnemyData.arm_length and shown_position
# is_moving_up      it goes to the place that it was given, and doesn't fight yet
# is_in_line        it stopped on its way, because those ahead of it wait for room
#
# The rest repeats what is known here, and is set along with it: data, weapon, flight,
# unit_target, goes_for and territory.

## Building node this unit is currently attacking (null if none).
var attack_target: Node3D = null:
	set(value):
		attack_target = value
		foe_cell = -1 if value == null else BuildGrid.nearest_cell_of(value, position)

## The player's unit it is fighting, or null. Takes precedence over attack_target.
var unit_target: PlayerUnit = null:
	set(value):
		unit_target = value
		is_at_unit = value != null

## What it fights with.
var weapon: Weapon = null:
	set(value):
		weapon = value
		arm = value

## Dead, and Deaths shows how. It isn't one of the bodies yet.
var is_dying: bool = false

## Set while an explosion throws it. It does nothing else then.
var flight: Flight = null:
	set(value):
		flight = value
		flying = value

## The offset it is moving to. Looked up again every now and then.
var wanted_offset: Vector3 = Vector3.ZERO

## Where it lives, if it isn't part of a wave, or null. It only leaves to chase the player; see Territories.
var territory: Territory = null:
	set(value):
		territory = value
		is_at_home = value != null
		if is_at_home:
			crowds = 1.0   # only the light troops of a wave swarm
## Where it stands guard there, how it walks, and seconds until it looks around again.
var post: Vector3 = Vector3.ZERO
var mover: Mover = null
var think_left: float = 0.0
## Seconds until it gives up chasing, or 0 if it doesn't.
var chase_left: float = 0.0
## It goes no further than the edge of its territory.
var keeps_in: bool = false

## The unit that it left its wave's way for, or null. See Holding.
var goes_for: PlayerUnit = null:
	set(value):
		goes_for = value
		is_after = value != null

## See HardGround: how far it has walked where the player can build, how far it had walked in all
## when that was last looked at, and the instance ids of the buildings whose wares it has seen.
var trodden: float = 0.0
var trod_at: float = 0.0
var stalls_seen: PackedInt64Array = []

## What it runs from while it is afraid.
var afraid_of: Vector3 = Vector3.ZERO
## Counts it if poison kills it, or null.
var poisoned_by: KillCount = null
## The share of its armor that is gone.
var corroded: float = 0.0

## Seconds until it heals those around it again, if it does that.
var mend_left: float = 0.0


## Where it is drawn on the ground.
func drawn_position() -> Vector3:
	var result := position + lateral_offset
	result.y = 0.0
	return result


## Where one sees it, which is further back for a large one that attacks. Only to draw something at it.
func shown_position() -> Vector3:
	return drawn_position() - facing * backed


## The spot of it that somebody at another spot can hit.
func spot_towards(_from: Vector3) -> Vector3:
	return drawn_position()


## Take on what a hit does. What throws it or makes it run is up to HordeManager. dealt is the
## damage of that hit before armor, and count that of whoever did it, for poison.
func suffer(
		effect: HitEffect, from: Vector3, dealt: float = 0.0, count: KillCount = null) -> void:
	corroded = minf(corroded + effect.corrodes, 1.0)
	if effect.marks > 0.0 and (marked_for <= 0.0 or effect.marks >= marked_by):
		marked_for = effect.mark_time
		marked_by = effect.marks
	if effect.slows > 0.0:
		slow(effect.slows * (effect.slows_heavy if is_heavy else 1.0), effect.slow_time)
	if is_living and not is_building():
		if effect.poisons > 0.0 and dealt > 0.0:
			poison_left += dealt * effect.poisons
			poison_rate = poison_left / effect.poison_time
			poisoned_by = count
		if effect.stings > 0.0:
			stung_by = maxf(effect.stings, stung_by if stung_for > 0.0 else 0.0)
			stung_for = maxf(stung_for, effect.sting_time)
			if count != null:
				poisoned_by = count
	if effect.stuns > 0.0:
		if effect.stun_chance >= 1.0 or randf() < effect.stun_chance:
			stun(effect)
	elif effect.frightens > 0.0 and can_be_shaken() and data.weight <= effect.frightens_to:
		afraid_for = effect.frightens
		afraid_of = from
		steady_for = effect.frightens + HitEffect.SHAKES_OFF
	is_affected = true


## It can't do anything for a while, unless it is too heavy for that or was stunned a moment ago.
func stun(effect: HitEffect) -> void:
	if not can_be_shaken() or data.weight < effect.stuns_from:
		return
	stunned_for = effect.stuns * (data.conducts if effect.is_electric else 1.0)
	if data.armor_kind == ArmorAbility.Kind.MEDIUM:
		stunned_for *= effect.stuns_medium
	elif data.is_heavy:
		stunned_for *= effect.stuns_heavy
	steady_for = stunned_for + HitEffect.SHAKES_OFF
	is_affected = true


## Whether it can be stunned or frightened now.
func can_be_shaken() -> bool:
	return steady_for <= 0.0 and not is_building()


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
	if not stalls_seen.is_empty():
		result["stalls_seen"] = Array(stalls_seen).map(links.number_of_id)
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
	for number: int in saved.get("stalls_seen", []):
		stalls_seen.append(links.id_of(number))
	if mover != null:
		mover.speed = speed
		mover.facing = facing
