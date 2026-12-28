## ResearchAbility — works out technologies, one at a time. Research does this, for buildings.
class_name ResearchAbility
extends Ability

## Everything that can be researched here, besides the upgrades of the units that are trained
## here, or null.
@export var tree: TechTree = null

## Seconds of research done per second.
@export var power: float = 1.0


## The research of a type of building, or null.
static func of(data: EntityData) -> ResearchAbility:
	return data.find_ability(ResearchAbility) as ResearchAbility
