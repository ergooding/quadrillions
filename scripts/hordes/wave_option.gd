## WaveOption — how one role takes part in the waves of a WaveSchedule.
class_name WaveOption
extends Resource

## The civilization of the world says who that is.
@export var role: Civilization.Role = Civilization.Role.RUNNER

## How many times its worth it takes up of a wave's strength, for what is more dangerous than its
## size says.
@export var counts_as: float = 1.0

## The first wave it can be in, counted from 1.
@export var from_wave: int = 1

## How likely it is to be picked, compared to the others.
@export var weight: float = 1.0

## If more than 0, it isn't picked but leads every so many waves, and the final assault.
@export var leads_every: int = 0
