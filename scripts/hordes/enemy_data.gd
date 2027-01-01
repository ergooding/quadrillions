## EnemyData — resource describing one enemy type.
## Add a type by creating a .tres in res://resources/enemy_data/ and using it in
## a wave schedule. No code changes needed.
##
## Every type needs a MoveAbility and an AttackAbility: enemies head for the Town Hall, and
## break through what closes their way. The reach of the attack is how close they come to
## the edge of a building.
class_name EnemyData
extends EntityData

## It stops to fight the player's units that come this close, but doesn't leave
## its way for them.
@export var unit_reach: float = 1.2

## How long it goes on after the player when it belongs to a Territory. It chases whoever is
## within pursuit_range cells of it, wherever that leads, and gives up once nobody was there
## for pursuit_time seconds.
@export var pursuit_range: float = 16.0
@export var pursuit_time: float = 12.0

## Whom it would rather fight: those who do this in a fight seem this many times as close. NONE has
## nobody it goes for.
@export var hunts: EntityData.Role = EntityData.Role.NONE
const HUNTED_SEEM: float = 0.35

@export_group("Flow")

## Seconds it takes to turn. Heavy, slow-turning types swing wide around corners.
@export var momentum: float = 0.35

## How far its streams spread out, in cells to each side. Every enemy keeps to a lane
## of its own within that.
@export var spread: float = 4.0

## How much of the terrain's drag, climbs and slides it feels. 0 ignores the ground, 1 is
## normal, more than 1 is bothered more.
@export var terrain_sensitivity: float = 1.0

## How far the run's seed bends its ways. 0 always takes the quickest way.
@export var wander: float = 0.6

## Color of its stream in the route preview.
@export var route_color: Color = Color(1.0, 0.36, 0.16)

@export_group("")

## What every kill yields, as resource id -> amount.
@export var loot: Dictionary = {}

## One of these is picked at random for each kill and added to the loot.
@export var loot_choices: Array[LootChoice] = []

## How much larger or smaller than others of its type one can be, as a share.
@export var variety: float = 0.12

## Radius of its body, and of the capsule it is without a model.
@export var radius: float = 0.3

## For the large ones, 0 for the rest, all in world units: how far before its middle its body ends
## while it walks, and how far and how high its blows land or its shots leave it. It is drawn that far
## away from what it attacks. Only a look, and it must fit the model. See Swarm.stand_off.
@export var front: float = 0.0
@export var arm_length: float = 0.0
@export var arm_height: float = 0.0

## It bursts into a splat when it dies, where others fall over. What else can happen to it is in
## its DeathLook. For the smallest, who come
## in such numbers that their bodies would cover the ground.
@export var splats: bool = false


## True if it has these parts. See HordeManager, which sets them before the first one comes,
## because every enemy needs to know in every frame.
var mends: bool = false
var shoots: bool = false
var shields: bool = false
## From its MoveAbility.
var weight: float = 1.0
## What it is made of, and whether its armor is heavy: how the elements work on it.
var is_living: bool = false
var armor_kind: ArmorAbility.Kind = ArmorAbility.Kind.LIGHT
var is_heavy: bool = false
var conducts: float = 1.0


func look_up_parts() -> void:
	shields = ShieldAbility.of(self) != null
	mends = MendAbility.of(self) != null
	shoots = AttackAbility.of(self) != null and AttackAbility.of(self).is_ranged()
	var move := MoveAbility.of(self)
	weight = move.weight if move != null else 1.0
	is_living = made_of().is_poisonable
	conducts = made_of().conducts
	armor_kind = ArmorAbility.kind_of(self)
	is_heavy = armor_kind == ArmorAbility.Kind.HEAVY


## How much of the room in a gap one takes up, compared to one with a radius of 0.2 and a
## speed of 3: small and fast ones are through sooner. See FlowField.ROOM_PER_CELL.
func room_taken() -> float:
	return radius / 0.2 * 3.0 / MoveAbility.of(self).speed


## What one kill yields, as resource id -> amount.
func roll_loot() -> Dictionary:
	var result := loot.duplicate()
	var choice := _pick_choice()
	if choice != null:
		for type: String in choice.amounts:
			result[type] = result.get(type, 0) + choice.amounts[type]
	return result


func _pick_choice() -> LootChoice:
	var total := 0.0
	for choice: LootChoice in loot_choices:
		total += choice.weight
	var roll := randf() * total
	for choice: LootChoice in loot_choices:
		roll -= choice.weight
		if roll < 0.0:
			return choice
	return null if loot_choices.is_empty() else loot_choices.back()


func _can_live() -> bool:
	return true


## How far away one of the player's units seems to it, which is closer if it hunts that kind.
func seems(distance: float, whom: EntityData) -> float:
	return distance * HUNTED_SEEM if hunts != Role.NONE and whom.role == hunts else distance
