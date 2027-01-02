## IntelligenceAbility — thinks for so many towers for as long as it stands. Economy adds it all up.
class_name IntelligenceAbility
extends Ability

## How much of the towers' BuildingData.intelligence it can take care of.
@export var amount: int = 0


## The intelligence of a type of building, or null.
static func of(data: EntityData) -> IntelligenceAbility:
	return data.find_ability(IntelligenceAbility) as IntelligenceAbility
