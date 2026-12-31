## StallAbility — locals of a wave who come past stop for a moment to look at the wares, once at each
## building that has it. In turn they leave the building alone unless it closes their only way, as
## they do walls; see BuildingData.lure. For buildings: HardGround does the work.
class_name StallAbility
extends Ability

## In cells from the edge of the building.
@export var radius: float = 2.0
@export var seconds: float = 2.0
## Nobody stops at more of them than this.
@export var most: int = 3


## The stall of a type of building, or null.
static func of(data: EntityData) -> StallAbility:
	return data.find_ability(StallAbility) as StallAbility
