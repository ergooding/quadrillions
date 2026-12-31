## WaveOption — how one role takes part in the waves of a WaveSchedule.
class_name WaveOption
extends Resource

## The civilization of the world says who that is.
@export var role: Civilization.Role = Civilization.Role.RUNNER

## How many times its worth it takes up of a wave's strength, for what is more dangerous than its
## size says.
@export var counts_as: float = 1.0

## The first wave it can be picked for, counted from 1.
@export var from_wave: int = 1

## How likely it is to be picked, compared to the others. 0 never is.
@export var weight: float = 1.0

## The share of a wave's strength that it always has, from the wave always_from on, besides what it
## gets when it is picked. For the steps between the weakest and the war machines, which the player
## has to see coming, so that chance can't leave them out.
@export_range(0.0, 1.0) var always_share: float = 0.0
@export var always_from: int = 1

## If more than 0, it isn't picked but leads every so many waves, and the final assault.
@export var leads_every: int = 0

## How many lead the first wave of a run that has any, and how many more every one after that.
@export var first_leaders: int = 1
@export var more_leaders: int = 1
