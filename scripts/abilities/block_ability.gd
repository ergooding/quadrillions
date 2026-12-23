## BlockAbility — nobody gets past it, and nothing can be built where it stands. For
## scattered things only: Terrain closes their cells. Buildings always block.
class_name BlockAbility
extends Ability


## The blocking of a type of scattered thing, or null.
static func of(data: EntityData) -> BlockAbility:
	return data.find_ability(BlockAbility) as BlockAbility
