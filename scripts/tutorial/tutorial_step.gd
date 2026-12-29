## TutorialStep — one thing that the tutorial teaches: what the quartermaster has to say about
## it, and what to do in plain words. {direction} in either is where the nearest settlement of
## the natives lies, such as "to the upper left".
class_name TutorialStep
extends Resource

## Saved games name the step by this.
@export var id: String = ""
@export var title: String = ""

## In the quartermaster's voice, see scripts/help/CLAUDE.md. Nothing that has to be known may
## only be in here.
@export_multiline var words: String = ""

## What to do, and with which keys.
@export_multiline var task: String = ""

## Notices that it is done. Without one, the player only reads and goes on.
@export var check: TutorialCheck = null

## The button of this building or unit blinks, or the page it is on. May be null.
@export var points_to: EntityData = null


## Seconds that it takes to read.
func reading_time() -> float:
	return (words + " " + task).split(" ", false).size() * 0.3
