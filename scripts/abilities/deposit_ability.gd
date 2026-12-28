## DepositAbility — units with a GatherAbility can gather a resource from it. For
## scattered things only: Gathering divides them among the units.
class_name DepositAbility
extends Ability

## Resource it holds: "stone" or "timber". It never runs out.
@export var resource: String = ""


## The deposit in a type of scattered thing, or null.
static func of(data: EntityData) -> DepositAbility:
	return data.find_ability(DepositAbility) as DepositAbility
