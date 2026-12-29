## FireRecipe — how fire spreads and what it does. How well something burns comes from what
## it is made of instead; see Substance.
class_name FireRecipe
extends Resource

@export_group("Spreading")
## Chance per second that a burning cell sets fire to one beside it, in calm and dry weather,
## if both were perfect fuel. The materials and the weather make it less.
@export var spread: float = 0.16
## How much likelier fire goes with the wind than in calm, for each cell per second of
## wind. Against the wind it is less likely by as much.
@export var wind_push: float = 0.3
## In a wind faster than this, sparks also jump over a cell.
@export var jump_wind: float = 3.0
## Rain this heavy, from 0 to 1, stops all spreading.
@export var soaking_rain: float = 0.5
## Fires go out this many times faster in such rain.
@export var rain_quench: float = 5.0

@export_group("Harm")
## Damage per second to units and natives that stand in it.
@export var damage: float = 16.0
## Damage per second to a building that burns, as a share of its full health.
@export var building_damage: float = 0.03
## A burning building goes out this many times faster while it is being repaired.
@export var repair_quench: float = 5.0

@export_group("Burning bodies")
## Damage per second to one who is on fire. Armor doesn't help against it.
@export var body_damage: float = 5.0
## The same as a share of its full health, on top of that, so that giants feel it too.
@export var body_damage_share: float = 0.015
## Chance per second that somebody standing in a fire catches it, if they were perfect fuel.
@export var body_catches: float = 1.0
## Something that starts fires and hits only one target sets fire to who is this close to it.
@export var body_reach: float = 0.6

@export_group("Clearing")
## What has burnt down is cleared away every so many seconds, all at once.
@export var clear_interval: float = 2.0


## 0 in dry weather and 1 in rain that stops fire. here is what Weather.at says.
func soaked(here: Vector4) -> float:
	return clampf(here.y / soaking_rain, 0.0, 1.0)


## The damage per second to one who is on fire and has this much health when unhurt.
func body_damage_to(full_health: float) -> float:
	return body_damage + body_damage_share * full_health
