## ElevatorAbility — carries the player's units up and down the cliff it stands at. For
## buildings only: Elevators does the work, and NavManager leads the ways over it. Natives
## can't use it.
class_name ElevatorAbility
extends Ability

## The highest cliff it gets up, in world units. One level of the map is 2.5.
@export var highest: float = 5.5
## Cells of cliff between the building and the ground on top.
@export var bridges: int = 3
## World units per second up and down.
@export var speed: float = 1.4
## How many fit on the platform, counting everybody of a squad. Something wider than a cell
## needs all of it.
@export var room: int = 12


## The elevator of a type of building, or null.
static func of(data: EntityData) -> ElevatorAbility:
	return data.find_ability(ElevatorAbility) as ElevatorAbility
