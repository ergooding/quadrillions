## GameMode — resource describing a way to play. Every mission belongs to one, and what differs
## between them are the settings here, so that no system has to ask which mode it is.
class_name GameMode
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

## The player only sees what is near their buildings and units, and has to find the natives.
@export var has_fog: bool = false

## No wave comes until the player has found the first settlement.
@export var waits_for_contact: bool = false

## Seconds from then until all other settlements know about the player as well. Destroying the
## ones that know before that keeps the others from sending waves.
@export var warning_time: float = 300.0

## Reaching this wins every mission in this mode, whatever else it asks for, or null.
@export var always_wins: MissionGoal = null
