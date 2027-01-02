## WaveSchedule — resource with the rules that waves are made by. WavePlan makes them for a
## run. A wave has a strength, which is divided over enemy types by what each is worth: see
## EntityData.worth.
class_name WaveSchedule
extends Resource

## Every wave has these for at least plain_share of its strength.
@export var plain: WaveOption = null
@export_range(0.0, 1.0) var plain_share: float = 0.5

## The other types. A wave gets up to most_kinds of them.
@export var options: Array[WaveOption] = []
@export var most_kinds: int = 3

@export_group("Strength")
## Strength of the first wave, in Gun Towers, and how it goes up: with the number of waves before it, and
## with the square of that number.
@export var first_strength: float = 0.36
@export var more_each_wave: float = 3.6
@export var more_squared: float = 0.015
## The final assault is so many times as strong as a wave at that time.
@export var assault_strength: float = 2.2

## Where the natives wait for the first contact, the first wave is stronger the longer that took,
## and all others go on from there. The first free_wait seconds don't count, and after that every
## wait_per_wave seconds make each wave as strong as the next would have been. 0 never does.
@export var free_wait: float = 300.0
@export var wait_per_wave: float = 480.0

@export_group("Loot")
## Waves up to this strength, in Gun Towers, give all the loot of their natives, by resource. Organic
## material falls off soonest, because everybody gives some, and money last. Beyond it each gives
## less: a wave twice as strong gives 2 to the power of 1 - loot_falls times as much altogether. So
## with 0 nothing changes, and with 1 no wave gives more than one of this strength.
@export var full_loot_to: Dictionary = {"money": 8.0, "stone": 4.0, "timber": 4.0, "organic": 2.0}
@export_range(0.0, 1.0) var loot_falls: float = 0.75

@export_group("Time")
## Seconds before the first wave, the others and the final assault. They count from when the
## last enemy of the wave before has set out.
@export var first_delay: float = 120.0
@export var delay: float = 240.0
@export var assault_delay: float = 300.0
## Enemies that set out per second, at least. Large waves go faster, to be on their way within
## longest_spawn seconds. This is how dense a stream is, and with the size of a wave how long.
@export var spawn_rate: float = 4.0
@export var longest_spawn: float = 40.0

@export_group("Settlements")
## A wave comes from one more settlement after every so many waves, the nearest first. The
## final assault comes from all of them.
@export var waves_per_settlement: int = 2
