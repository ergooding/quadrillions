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
## For blows: how many in a second it takes for many, instead of many_from. Fewer are heard one by
## one, each as it lands. 0 to go by many_from.
@export var many_pace: float = 0.0
## Seconds between two of many then, on average, and each time different, so that they have no beat.
@export var many_rest: float = 0.5
## Instead of both in the direct feed: the full weight of it, which the drone can't take in. Guns
## and whatever explodes have one. For a blow, only those of whoever is selected play it.
@export var close: Array[AudioStream] = []
## Instead of close, for what the direct feed takes in from far away. It has to be wet, hard or
## whatever it is below 1,300 hertz, because nothing higher arrives. A kind that has it is heard by
## itself near, in the middle and afar, with its own most in each, so that the near ones don't take
## the place of the others.
@export var afar: Array[AudioStream] = []
## In decibels, close by.
@export var loudness: float = -6.0
## Decibels by which its files are quieter than others, because they are shaped. It is made up for when
## it is played, and doesn't count for how much it matters. Not for close, unless it is a blow.
## See art/shaper/rounds/.
@export var makeup: float = 0.0
## How much it matters, from 0 to 1. What matters more is heard first when there is too much, and
## from higher up.
@export_range(0.0, 1.0) var weight: float = 0.3
## How many of it are heard at the same time. See also afar.
@export var most: int = 4
## How much higher or lower each can be, as a share.
@export var variety: float = 0.12
## How much quieter one can be than another, in decibels.
@export var unevenness: float = 0.0
## True for a blow by hand. In the direct feed, those of whoever is selected stand out.
@export var is_blow: bool = false
