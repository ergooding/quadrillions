## SoundSet — what somebody or something sounds like, so that the player can tell who fights
## where. The files are in resources/sound_data/sets/, and an EntityData names one. Types that
## are alike share one. What a set leaves out comes from the SoundRecipe.
class_name SoundSet
extends Resource

## For a building that stands still: a loop that is heard while it is selected. Nothing in it
## should beat or sound like something that happens. Units have none.
@export var own: AudioStream = null
## Each step of a unit or a walking building. Of a squad, everybody takes their own.
@export var step: SoundKind = null
## Instead of it while several giants walk, for a step that gets on the nerves in numbers.
@export var step_in_group: SoundKind = null
## How many cells lie between two steps, or 0 for one in every round of its walk.
@export var step_length: float = 0.0
## True for giants, whose steps are heard of all of them. Others only while they are selected.
@export var is_always_heard: bool = false
## A blow by hand. Shots are in the ShotLook of the weapon.
@export var strike: SoundKind = null
@export var death: SoundKind = null
