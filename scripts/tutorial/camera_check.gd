## CameraCheck — the player has moved the camera this far and zoomed, since the step began.
class_name CameraCheck
extends TutorialCheck

@export var distance: float = 8.0
## By what factor the camera has to come closer or go further away.
@export var zoom: float = 1.2


func is_done(tutorial: Tutorial) -> bool:
	return tutorial.camera_way >= distance and tutorial.camera_zoom >= zoom
