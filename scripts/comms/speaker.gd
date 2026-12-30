## Speaker — somebody who talks to the player through a CommsPanel.
class_name Speaker
extends Resource

@export var display_name: String = ""
## A picture in IconArt.
@export var icon: String = ""

## Heard before the first line of each note, or null.
@export var opening: AudioStream = null
@export var opening_loudness: float = 0.0   ## in decibels
## Seconds until the first letter comes.
@export var opening_time: float = 0.0
## Short noises that are heard while the letters appear, one after the other, in place of a real
## voice.
@export var voice: Array[AudioStream] = []
@export var voice_loudness: float = 0.0
## Seconds from one noise to the next.
@export var voice_pace: float = 0.07
## How much higher or lower a noise can be, as a share.
@export var voice_spread: float = 0.12
