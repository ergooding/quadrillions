## TutorialData — what the quartermaster teaches on a world, in order. Belongs to a
## MissionData.
class_name TutorialData
extends Resource

@export var speaker: Speaker = null

## Shown with the world in the sector, before the expedition.
@export var departure: TutorialStep = null
## Shown while the player picks where to land.
@export var landing: TutorialStep = null
## Shown during the run.
@export var steps: Array[TutorialStep] = []
## Shown in the sector once the world is captured, while the player picks a doctrine.
@export var homecoming: TutorialStep = null
