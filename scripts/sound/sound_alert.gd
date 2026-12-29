## SoundAlert — a signal that is always heard, such as that of a wall under attack. SoundRecipe
## has all of them, and SoundAlerts plays them.
class_name SoundAlert
extends Resource

@export var sound: AudioStream = null
## In decibels.
@export var loudness: float = -8.0
## Of two at once, the one with the higher rank goes first.
@export var rank: int = 0
## Seconds until it can come again.
@export var wait: float = 6.0
