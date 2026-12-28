## UpkeepAbility — costs something for as long as it lives. Economy collects it, for units and
## finished buildings. If there isn't enough, nobody dies, but whoever has it hits less hard.
class_name UpkeepAbility
extends Ability

## Resource id -> amount per minute.
@export var per_minute: Dictionary = {}

## While upkeep can't be paid in full, it does this share of its damage.
@export_range(0.0, 1.0) var unpaid_damage: float = 0.5


## The upkeep of a type of building or unit, or null.
static func of(data: EntityData) -> UpkeepAbility:
	return data.find_ability(UpkeepAbility) as UpkeepAbility
