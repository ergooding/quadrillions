## EnemyData — resource describing one enemy type.
## Add a type by creating a .tres in res://resources/enemy_data/ and using it in
## a wave schedule. No code changes needed.
class_name EnemyData
extends Resource

## Unique string identifier, e.g. "zombie".
@export var id: String = ""

## Human-readable name.
@export var display_name: String = ""

## Hit-points at spawn.
@export var max_health: float = 10.0

## Each unit gets a random speed in this range (world units per second).
@export var min_speed: float = 2.5
@export var max_speed: float = 3.5

## Damage dealt to a building per hit, and seconds between hits.
@export var attack_damage: float = 5.0
@export var attack_interval: float = 1.0

## How close it comes to the edge of a building to attack it.
@export var attack_range: float = 0.5

## It stops to fight the player's units that come this close, but doesn't leave
## its way for them.
@export var unit_reach: float = 1.2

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

## Placeholder capsule look.
@export var color: Color = Color(0.55, 0.05, 0.05, 1.0)
@export var radius: float = 0.3
@export var height: float = 1.2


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
