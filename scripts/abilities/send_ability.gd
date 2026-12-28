## SendAbility — natives of the waves set out from it. NativeBuildings knows which of these stand,
## and WaveSpawner divides a wave evenly over them. For native buildings only.
class_name SendAbility
extends Ability

## Natives come out this far around its middle, in world units.
@export var spread: float = 1.4


## The sending of a type of native building, or null.
static func of(data: EntityData) -> SendAbility:
	return data.find_ability(SendAbility) as SendAbility
