## CrowdLayer — a loop that is part of the sound of a crowd of natives while it has a certain size.
## SoundRecipe has all of them, and CrowdSounds blends them.
class_name CrowdLayer
extends Resource

@export var sound: AudioStream = null
## In decibels, with a crowd of the right size close by.
@export var loudness: float = -8.0
## It begins with a crowd of so many, and is all there with so many.
@export var begins: float = 1.0
@export var full: float = 8.0
## It fades from so many on, and is gone with so many. 0 is never.
@export var fades: float = 0.0
@export var gone: float = 0.0
## As in SoundKind.
@export_range(0.0, 1.0) var weight: float = 0.5


## The share of it that is heard with a crowd of so many, from 0 to 1.
func share_of(count: float) -> float:
	if count <= 0.0:
		return 0.0
	# By ratio, because twice as many is the same step whatever the number.
	var result := clampf(inverse_lerp(log(begins * 0.5), log(full), log(count)), 0.0, 1.0)
	if gone > 0.0:
		result *= 1.0 - clampf(inverse_lerp(log(fades), log(gone), log(count)), 0.0, 1.0)
	return result
