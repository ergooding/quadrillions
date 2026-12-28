## DepositAbility — units with a GatherAbility can gather a resource from it. For
## scattered things only: Gathering divides them among the units.
class_name DepositAbility
extends Ability

## Resource it holds: "stone" or "timber". It never runs out.
@export var resource: String = ""

## How much of it a cell holds. Once that is taken, the cell is empty for good.
@export var amount: int = 40


## The deposit in a type of scattered thing, or null.
static func of(data: EntityData) -> DepositAbility:
	return data.find_ability(DepositAbility) as DepositAbility
