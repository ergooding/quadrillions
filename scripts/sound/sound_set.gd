## SoundSet — what somebody or something sounds like, so that the player can tell who fights
## where. The files are in resources/sound_data/sets/, and an EntityData names one. Types that
## are alike share one. What a set leaves out comes from the SoundRecipe.
class_name SoundSet
extends Resource

## A loop that is heard while one of them is selected.
@export var own: AudioStream = null
## A blow by hand. Shots are in the ShotLook of the weapon.
@export var strike: SoundKind = null
@export var death: SoundKind = null
