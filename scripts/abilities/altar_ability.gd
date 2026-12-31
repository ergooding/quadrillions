## AltarAbility — towers around it fire faster while it stands still. For buildings that walk.
## TowerSystem does the work. Several don't add up.
class_name AltarAbility
extends Ability

## In cells from the edge of the building to the middle of the tower.
@export var radius: float = 4.0
## How much faster, as a share.
@export var haste: float = 0.12


## The altar of a type of building, or null.
static func of(data: EntityData) -> AltarAbility:
	return data.find_ability(AltarAbility) as AltarAbility
