## TerritoryAbility — lets the player build around it, for as long as it stands. BuildArea adds
## up what all of them cover, for buildings.
class_name TerritoryAbility
extends Ability

## How far from the middle of the building the player can build, in cells.
@export var radius: float = 16.0


## The territory of a type of building, or null.
static func of(data: EntityData) -> TerritoryAbility:
	return data.find_ability(TerritoryAbility) as TerritoryAbility
