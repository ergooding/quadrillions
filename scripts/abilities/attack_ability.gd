## AttackAbility — fights the other side. TowerSystem does this for buildings,
## UnitManager for units and HordeManager for enemies, all with a Weapon.
class_name AttackAbility
extends Ability

## Attacks that reach this far are drawn as shots.
const SHOT_RANGE: float = 2.0
## How blows by hand look that have no `impact` of their own, by the type of their damage.
const BLOWS: Dictionary = {
	ArmorAbility.Damage.SLASH: preload("res://resources/impact_looks/slash.tres"),
	ArmorAbility.Damage.PIERCE: preload("res://resources/impact_looks/pierce.tres"),
	ArmorAbility.Damage.CRUSH: preload("res://resources/impact_looks/crush.tres"),
}
## The reach that these are made for.
const USUAL_REACH: float = 1.2

## Damage dealt per attack, and seconds between attacks.
@export var damage: float = 5.0
@export var interval: float = 1.0

## The types of damage it does, as ArmorAbility.Damage. Several share the damage equally.
@export var types: PackedInt32Array = []

## How close an enemy must be to be hit, in world units. Below about 1.5 it can't
## reach over a wall.
@export var reach: float = 1.1

## It does all of its damage this close to whoever attacks. Further out it does less, down to
## far_share at the end of its reach. 0 does the same everywhere. For attacks on natives only.
@export var full_reach: float = 0.0
@export_range(0.0, 1.0) var far_share: float = 1.0

## The chance that a shot hits, as close as full_reach and at the end of its reach. Of a splash,
## everybody in it has that chance by themselves. Native buildings are never missed. See
## Weapon.whom_it_hits. For towers only, as is the next one.
@export_range(0.0, 1.0) var accuracy: float = 1.0
@export_range(0.0, 1.0) var far_accuracy: float = 1.0

## What flies in a high arc lands anywhere within so much of its target, at any distance.
@export var strays: float = 0.0

## How much further shots reach for every unit of height the target is lower, as a
## share of reach. One level of the map is 2.5 high.
@export var height_bonus: float = 0.1

## What its shots look like, or null for a plain one.
@export var look: ShotLook = null

## What one sees where its blow lands, for large ones that strike by hand. null is what its type of
## damage has, see impact_look.
@export var impact: ImpactLook = null

## Color of its shots.
@export var shot_color: Color = Color(1.0, 0.9, 0.2)

## It can't hit anything closer than this.
@export var least_reach: float = 0.0

## Everything of the other side this close to what was hit is hurt as well. 0 hits one.
@export var splash: float = 0.0

## The share of the damage that is left at the edge of the splash. 1 hurts everybody in it alike.
@export_range(0.0, 1.0) var splash_edge: float = 1.0

## The share of its force that a splash loses with everybody it hits, from the middle outwards, so
## that a dense crowd stops it. 0 never runs out. Only for attacks on natives, as is splash_edge.
@export_range(0.0, 1.0) var splash_spent: float = 0.0

## It throws everybody around what was hit, on both sides, or null. That is drawn as an
## explosion, and doesn't hurt anybody by itself.
@export var push: Push = null

## How likely a hit is to set fire to the ground there, from 0 to 1, where that can burn.
@export var ignites: float = 0.0

## It flies in a high arc, so that cliffs don't stop it.
@export var is_lobbed: bool = false

## Seconds that what flies in a high arc is in the air. It follows whom it was shot at, and
## hits when it lands.
@export var air_time: float = 0.6

## Hits everybody within reach in front of it at once, over an angle this wide in degrees, rather
## than one target. A Push with it throws them. 0 is no sweep. Only for units.
@export_range(0.0, 360.0) var arc: float = 0.0

## Seconds from the start of a sweep until it lands. The ground it will hit is marked meanwhile.
@export var wind_up: float = 0.0
## Until then it turns with its target. Otherwise it goes where it was aimed when it began, so that
## whoever leaves in time isn't hit.
@export var follows_target: bool = false

## What it fights with instead when something is close enough for that, or null. For units only.
@export var at_close: AttackAbility = null

## How many times its damage it does to native buildings. For the player's units only.
@export var against_buildings: float = 1.0

## A shot flies on for its whole reach, and hits everybody this close to its line. 0 stops at
## whom it hits. For the player's units only, as are the next two.
@export var line: float = 0.0

## A shot goes on behind whom it was aimed at, and this share of its damage is left with everybody it
## goes through. Whoever stands in front of its target isn't hit. 0 stops at the target. For
## towers only.
@export_range(0.0, 1.0) var goes_through: float = 0.0

## So many are hit at once: the target, and the nearest others in reach.
@export var salvo: int = 1

## All shots of a salvo stay within a cone of so many degrees around its target, and those that find
## nobody else in there hit the same again. It keeps to that side until it reloads, or nobody is left
## there. 0 is all around. For towers only.
@export var cone: float = 0.0

## It fires so many times, interval seconds apart, and then has to reload for so many seconds. 0 never
## has to. Left alone for as long, it is full again. For towers only.
@export var rounds: int = 0
@export var reload: float = 0.0

## Only every so many shots carries its elements, for all of those together, so that what is fast
## doesn't stun or burn more than what is slow. For towers only.
@export var imbued_every: int = 1

## It does so many times its damage to natives with medium or heavy armor, on top of what the armor
## takes off.
@export var against_medium: float = 1.0
@export var against_heavy: float = 1.0

## The same, but only for those who are within full_reach.
@export var close_against_medium: float = 1.0
@export var close_against_heavy: float = 1.0

## Every further hit on the same target does this share of its damage more, up to so many times
## as much. Whoever has to do something else starts over. For enemies only, as is the next one.
@export var builds_up: float = 0.0
@export var most_built_up: float = 4.0

## Shoots at buildings before units, and at walls last. It stays with one that it has begun with.
@export var prefers_buildings: bool = false

## What else its hits do, or null.
@export var on_hit: HitEffect = null
## What it is imbued with. See Element.
@export var elements: Array[Element] = []

## How much weaker enemies hit for every unit of height they climbed to what they attack, as a
## share of damage. For enemies fighting hand to hand only.
@export var climb_loss: float = 0.12

## How many times its damage it does to each EntityData.Role, and last to whoever is large, which
## comes on top. Empty is the same to everybody. Only units and natives have it, and only
## against each other. From the tables.
@export_storage var against_roles: PackedFloat32Array = []

# What only the doctrines of the faction give, see TypeChange. 0 or 1 does nothing.
@export_group("From doctrines")
## Against native buildings that shoot, it does so many times its damage.
@export var against_towers: float = 1.0
## After so many seconds without an attack, the next one does rested_force times its damage. For
## towers only, as are the next ones up to brings_apart.
@export var rested_after: float = 0.0
@export var rested_force: float = 1.0
## How much faster it is for every other building of its type on the same run of wall, up to
## kin_most. See TowerSystem.
@export var kin_haste: float = 0.0
@export var kin_most: float = 0.0
## A shot does this share more damage for every unit of height that its target is lower.
@export var height_damage: float = 0.0
## It does tally_damage more for every tally_every natives that it has killed, up to tally_most.
@export var tally_every: int = 0
@export var tally_damage: float = 0.0
@export var tally_most: float = 0.0
## Every so many shells bring so many more, which land this far around the target.
@export var brings_every: int = 0
@export var brings: int = 0
@export var brings_apart: float = 3.0
## Every native that dies within hoard_radius adds this share to the next sweep, up to hoard_most.
## For units.
@export var hoards: float = 0.0
@export var hoard_radius: float = 3.0
@export var hoard_most: float = 1.0

## A target this much higher than the attacker is behind the edge of a cliff, if one lies
## between them.
const CLIFF_RISE: float = 1.5
## How far from the line of a shot that goes through somebody others are still hit.
const THROUGH_WIDTH: float = 0.4
## Such a shot ends when less than this share of its damage is left.
const LEAST_THROUGH: float = 0.1
## A shot that misses hits somebody else this close to its target, if anybody is there.
const MISS_WIDTH: float = 1.0
## A splash ends when less than this share of its force is left.
const LEAST_SPLASH: float = 0.001
## The least that is left of a hit after climbing.
const LEAST_FORCE: float = 0.5


## The attack of a type of building, unit or enemy, or null.
static func of(data: EntityData) -> AttackAbility:
	return data.find_ability(AttackAbility) as AttackAbility


func is_ranged() -> bool:
	return reach >= SHOT_RANGE and not is_sweep()


func is_sweep() -> bool:
	return arc > 0.0


## What one sees where a blow of it lands, or null: shots and sprays have a look of their own.
func impact_look() -> ImpactLook:
	if impact != null or is_ranged() or look != null:
		return impact
	for type: int in types:
		if BLOWS.has(type):
			return BLOWS[type]
	return null


## How large that is drawn. Whoever reaches further is larger.
func impact_size() -> float:
	return 1.0 if impact != null else clampf(reach / USUAL_REACH, 0.8, 1.5)


## The reach to ground that lies this much lower. Higher ground doesn't shorten it.
func reach_down(drop: float) -> float:
	return reach * (1.0 + height_bonus * maxf(drop, 0.0)) if is_ranged() else reach


## True if it does less the further away somebody is.
func weakens() -> bool:
	return full_reach > 0.0 and far_share < 1.0 and full_reach < reach


## The share of its damage that it does to somebody at a spot. Shots that reach further down a
## slope also keep their damage for longer, and some gain by the height. whom is who stands there, for
## attacks that are better against some armor up close.
func share_at(from: Vector3, spot: Vector3, whom: EntityData = null) -> float:
	var force := 1.0
	if height_damage > 0.0:
		force += height_damage * maxf(
			Terrain.ground_height(from) - Terrain.ground_height(spot), 0.0)
	if not weakens():
		return force
	var far := _how_far(from, spot)
	if far <= 0.0:
		return force * (1.0 if whom == null or not is_better_close()
			else close_force_against(ArmorAbility.kind_of(whom)))
	return force * lerpf(1.0, far_share, far)


## True if a shot of it can miss.
func may_miss() -> bool:
	return accuracy < 1.0 or far_accuracy < 1.0


## The chance that it hits somebody at a spot, which falls off over the same ground as its damage.
func chance_at(from: Vector3, spot: Vector3) -> float:
	return lerpf(accuracy, far_accuracy, _how_far(from, spot)) if may_miss() else 1.0


## How far a spot is on the way from full_reach, which is 0, to the end of its reach, which is 1.
func _how_far(from: Vector3, spot: Vector3) -> float:
	var way := spot - from
	way.y = 0.0
	var stretch := reach_down(Terrain.ground_height(from) - Terrain.ground_height(spot)) / reach
	return clampf(
		(way.length() / stretch - full_reach) / maxf(reach - full_reach, 0.001), 0.0, 1.0)


## How far from its target what flies in a high arc comes down this time.
func stray() -> Vector3:
	if strays <= 0.0:
		return Vector3.ZERO
	return Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * strays * sqrt(randf())


## The furthest it reaches from a height. No ground is lower than 0.
func longest_reach(height: float) -> float:
	return reach_down(height)


## True if an attacker standing at a height can hit something at another spot. Buildings in
## between never matter, by design; only cliffs do.
func can_reach(from: Vector3, height: float, to: Vector3) -> bool:
	var distance := from.distance_to(to)
	if distance > longest_reach(height) or distance < least_reach:
		return false
	if not is_ranged():
		return true
	return spare_reach(from, height, to, Terrain.ground_height(to)) >= 0.0


## True if a sweep from a spot towards a side hits something at another spot.
func is_in_sweep(from: Vector3, facing: Vector3, spot: Vector3) -> bool:
	var out := spot - from
	out.y = 0.0
	var distance := out.length()
	return distance <= reach and (
		distance < 0.01 or out.angle_to(facing) <= deg_to_rad(arc * 0.5))


## How much reach is left over at a spot with a height, or less than 0 if it can't be hit.
## RangeOutline draws the line where this is 0.
func spare_reach(from: Vector3, height: float, to: Vector3, to_height: float) -> float:
	var distance := from.distance_to(to)
	var spare := minf(reach_down(height - to_height) - distance, distance - least_reach)
	if spare >= 0.0 and is_ranged() and not is_lobbed and to_height - height > CLIFF_RISE:
		if Terrain.is_cliff_between(from, to):
			return -0.25
	return spare


## Seconds from one attack to the next on average, reloading included. For whoever shows or compares
## how fast it is.
func mean_interval() -> float:
	return interval if rounds <= 0 else (interval * (rounds - 1) + reload) / rounds


## What a native with this kind of armor multiplies its damage with, before the armor.
func force_against(kind: ArmorAbility.Kind) -> float:
	match kind:
		ArmorAbility.Kind.MEDIUM:
			return against_medium
		ArmorAbility.Kind.HEAVY:
			return against_heavy
	return 1.0


## What it multiplies its damage with against what somebody does in a fight.
func force_on(data: EntityData) -> float:
	if against_roles.is_empty() or data.role == EntityData.Role.NONE:
		return 1.0
	return against_roles[data.role] * (
		against_roles[-1] if data.worth >= EntityData.LARGE_FROM else 1.0)


## What it multiplies its damage with against this kind of armor within full_reach, on top of that.
func close_force_against(kind: ArmorAbility.Kind) -> float:
	match kind:
		ArmorAbility.Kind.MEDIUM:
			return close_against_medium
		ArmorAbility.Kind.HEAVY:
			return close_against_heavy
	return 1.0


## True if it does more to armor within full_reach than its damage says.
func is_better_close() -> bool:
	return weakens() and (close_against_medium != 1.0 or close_against_heavy != 1.0)


## True if a splash doesn't do the same to everybody in it.
func fades() -> bool:
	return splash > 0.0 and (splash_edge < 1.0 or splash_spent > 0.0)


## The share of the damage that a splash does this far from its middle, after it has hit so many
## who were closer.
func splash_share(distance: float, closer: int) -> float:
	return lerpf(1.0, splash_edge, clampf(distance / splash, 0.0, 1.0)) * pow(
		1.0 - splash_spent, closer)


## How many a splash hits before so little is left of its force that it no longer matters.
func most_hit() -> int:
	if splash_spent <= 0.0:
		return HordeManager.MAX_UNITS
	return ceili(log(LEAST_SPLASH) / log(1.0 - minf(splash_spent, 0.999)))


## What is left of an enemy's hit after climbing this much to what it attacks, from 0 to 1.
func climb_force(rise: float) -> float:
	if is_ranged():
		return 1.0
	return clampf(1.0 - climb_loss * rise, LEAST_FORCE, 1.0)


## What a hit does to something of a type, after its armor. With several types of damage, each
## does an equal part and meets the armor against it. With none, as for fire, no armor helps.
## pierced is the share of the armor that it goes through. stands is true for a unit that closes
## the way.
static func damage_to(
		data: EntityData, amount: float, types: PackedInt32Array, pierced: float = 0.0,
		stands: bool = false) -> float:
	var armor := ArmorAbility.of(data) if not types.is_empty() else null
	if armor == null:
		return amount
	var taken := 0.0
	for type: int in types:
		taken += 1.0 - armor.share_against(type, stands, pierced)
	return amount * taken / types.size()
