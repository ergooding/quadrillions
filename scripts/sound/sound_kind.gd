## SoundKind — something that is heard once each time it happens, such as a shot or a death. The
## files are in resources/sound_data/. A ShotLook names the one for its shots, and SoundRecipe
## all others. SoundVoices plays them.
class_name SoundKind
extends Resource

## One of these is picked at random.
@export var sounds: Array[AudioStream] = []
## Instead of them, for when at least so many happen at once in the same place. It should be one
## heavier sound, and not several of the light ones.
@export var many: Array[AudioStream] = []
@export var many_from: int = 4
## Instead of both in the direct feed: the full weight of it, which the drone can't take in. Guns
## and whatever explodes have one.
@export var close: Array[AudioStream] = []
## In decibels, close by.
@export var loudness: float = -6.0
## How much it matters, from 0 to 1. What matters more is heard first when there is too much, and
## from higher up.
@export_range(0.0, 1.0) var weight: float = 0.3
## How many of it are heard at the same time.
@export var most: int = 4
## How much higher or lower each can be, as a share.
@export var variety: float = 0.12
