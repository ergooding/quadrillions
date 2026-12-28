## ChargeAbility — gets faster on a straight way, and hits harder with the first blow after it.
## A turn ends it. FlowField.step does the running, so that the route preview knows it, and
## HordeManager the blow. For enemies on their way with a wave only.
class_name ChargeAbility
extends Ability

## So far it has to go straight, in world units, before it charges.
@export var run_up: float = 8.0

## How many times as fast it is then.
@export var faster: float = 2.0

## How many times its damage the first blow does.
@export var blow: float = 3.0

## The first blow throws the player's units in front of it, or null.
@export var push: Push = null


## The charge of a type of enemy, or null.
static func of(data: EntityData) -> ChargeAbility:
	return data.find_ability(ChargeAbility) as ChargeAbility
