## GameMode — resource describing a way to play. Every mission belongs to one, and what differs
## between them are the settings here, so that no system has to ask which mode it is.
class_name GameMode
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

## The player only sees what is near their buildings and units, and has to find the natives.
@export var has_fog: bool = false

## No wave comes until the player has found the first settlement. How strong the waves get
## meanwhile is in WaveSchedule.
@export var waits_for_contact: bool = false

## Seconds from then until all other settlements know about the player as well. They
## know at once if none of those that the player has met can send natives any more.
@export var warning_time: float = 300.0

## Seconds that the first wave comes later if the first settlement that was met can't send
## natives any more by then.
@export var delay_if_beaten: float = 60.0

## Light troops that come with every wave on top of what the WaveSchedule of the world makes: so
## many with the first, so many more with each after it, and never more than most_light_troops.
## Like everything in a wave, they go by the danger of the world. See WavePlan.
@export var more_light_troops: int = 0
@export var more_light_each_wave: int = 0
@export var most_light_troops: int = 0

## The player can have the next wave come before its time, see WaveSpawner.call_next_wave.
@export var can_call_waves: bool = false

## Reaching this wins every mission in this mode, whatever else it asks for, or null.
@export var always_wins: MissionGoal = null
