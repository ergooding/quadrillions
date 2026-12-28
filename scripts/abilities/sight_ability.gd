## SightAbility — sees what is around it, for as long as it stands or lives. For buildings and
## units; Vision does the work. Who shoots sees at least as far as that, and who lets the player
## build sees all of that area, whatever is set here.
class_name SightAbility
extends Ability

## In cells, from its middle. Height and what is in between don't matter.
@export var radius: float = 10.0


## The sight of a type of building or unit, or null.
static func of(data: EntityData) -> SightAbility:
	return data.find_ability(SightAbility) as SightAbility
