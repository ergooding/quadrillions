## OrbitAbility — moves resources to and from the faction's stockpile in orbit. Orbit does
## this, for buildings.
class_name OrbitAbility
extends Ability

## How much of a resource goes in one shipment, and how much can be sent up or brought down.
@export var capacity: int = 100

## Seconds a shipment takes. A building handles one at a time.
@export var interval: float = 30.0

## What every launch costs on top, as resource id -> amount.
@export var fee: Dictionary = {}


## The launches of a type of building, or null.
static func of(data: EntityData) -> OrbitAbility:
	return data.find_ability(OrbitAbility) as OrbitAbility
