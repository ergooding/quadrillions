## GatherAbility — gathers a resource from what has a DepositAbility, and carries it to a
## building with an ExtractAbility in batches. Gathering hands out the work, to units only.
class_name GatherAbility
extends Ability

## Resource it gathers: "stone" or "timber".
@export var resource: String = ""

## How much it carries at once.
@export var batch: int = 6

## Seconds it takes to gather that much, for a building without upgrades. Those make it
## faster: see ImprovementStep.gather_factor.
@export var work_time: float = 16.0

## How close it must get to the edge of a deposit or building, in world units.
@export var reach: float = 1.0


## The gathering skill of a type of unit, or null.
static func of(data: EntityData) -> GatherAbility:
	return data.find_ability(GatherAbility) as GatherAbility
