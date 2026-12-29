## PlayerTask — what the player is asked to do right now. Give one to HUD.task: its title stands
## over the map, an arrow points at the button for it, and the box of the mission has the details.
class_name PlayerTask
extends RefCounted

## In a few words, such as "Build a Stone Cutter".
var title: String = ""
## How, and with which keys.
var detail: String = ""
## Such as "1/3", or "".
var progress: String = ""
var is_done: bool = false
## Such as "Lesson 3 of 15", or "".
var place: String = ""
## Titles of the last ones that were done.
var done_before: PackedStringArray = []
## What to build or train, or null.
var points_to: EntityData = null


func title_with_progress() -> String:
	return title if progress == "" or is_done else "%s  %s" % [title, progress]
