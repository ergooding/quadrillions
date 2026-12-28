## WaveOption — how one enemy type takes part in the waves of a WaveSchedule.
class_name WaveOption
extends Resource

@export var enemy: EnemyData = null

## How much of a wave's threat one takes up. A plain enemy is 1.
@export var threat: float = 1.0

## The first wave it can be in, counted from 1.
@export var from_wave: int = 1

## How likely it is to be picked, compared to the others.
@export var weight: float = 1.0

## If more than 0, it isn't picked but leads every so many waves, and the final assault.
@export var leads_every: int = 0
