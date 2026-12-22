## SuppliesAbility — supports population for as long as it stands. Economy adds
## it all up.
class_name SuppliesAbility
extends Ability

## How much population it can support.
@export var amount: int = 0


## The supplies of a type of building, or null.
static func of(data: EntityData) -> SuppliesAbility:
	return data.find_ability(SuppliesAbility) as SuppliesAbility
