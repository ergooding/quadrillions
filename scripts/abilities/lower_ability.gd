## LowerAbility — lets the player lower a building into the ground, so that everybody can pass,
## and raise it again. For buildings only: Lowering does the work, and BuildGrid knows which are
## down. The research it takes is in the commands, resources/command_data/lower.tres and raise.tres.
class_name LowerAbility
extends Ability

## Seconds it takes to go down. It closes the way until it is all the way down.
@export var lower_time: float = 1.5
## Seconds it takes to come up. It closes the way from the moment it starts.
@export var raise_time: float = 1.0
## Once some were raised while locals were on their way to the player, no others can be for so many
## seconds. Each further time during the same wave makes that rest_growth times as long. Otherwise
## the player could send a wave back and forth forever by closing one way after the other.
@export var rest_time: float = 15.0
@export var rest_growth: float = 2.0
## It is never shorter than this, whatever the faction has.
@export var least_rest: float = 3.0
## Locals right beside it are thrown back so many cells when it comes up.
@export var throws_back: float = 0.0


## Seconds until others can be raised, after some were so many times before during a wave.
func rest_after(times: int) -> float:
	return maxf(rest_time, least_rest) * pow(rest_growth, times)


## How a type of building is lowered, or null if it can't be.
static func of(data: EntityData) -> LowerAbility:
	return data.find_ability(LowerAbility) as LowerAbility
