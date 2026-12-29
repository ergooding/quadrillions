## SoundSet — what somebody or something sounds like, so that the player can tell who fights
## where. The files are in resources/sound_data/sets/, and an EntityData names one. Types that
## are alike share one. What a set leaves out comes from the SoundRecipe.
class_name SoundSet
extends Resource

## For a building that stands still: a loop that is heard while it is selected. Nothing in it
## should beat or sound like something that happens. Units have none.
@export var own: AudioStream = null
## Each step, for giants and walking buildings only, and how many cells lie between two.
@export var step: SoundKind = null
@export var step_length: float = 1.0
## A blow by hand. Shots are in the ShotLook of the weapon.
@export var strike: SoundKind = null
@export var death: SoundKind = null
