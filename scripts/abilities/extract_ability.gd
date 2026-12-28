## ExtractAbility — a node that units with a GatherAbility for the same resource bring what
## they gather to. It collects nothing by itself. For buildings only: Gathering sends the
## units out from here and takes in what they bring.
class_name ExtractAbility
extends Ability

## Resource it takes in: "stone" or "timber".
@export var resource: String = ""

## One of these comes with the building for free, or null. It must also be in the
## building's TrainAbility, which lets it out and trains more.
@export var worker: UnitData = null


## The extraction of a type of building, or null.
static func of(data: EntityData) -> ExtractAbility:
	return data.find_ability(ExtractAbility) as ExtractAbility
