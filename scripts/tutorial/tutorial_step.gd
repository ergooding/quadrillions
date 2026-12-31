## TutorialStep — one thing that the tutorial teaches: what the quartermaster says about it, and
## what to do in plain words. {direction} in either is where the nearest settlement of the natives
## lies, such as "to the upper left".
class_name TutorialStep
extends Resource

## Saved games name the step by this.
@export var id: String = ""

## The task in a few words, such as "Build a Stone Cutter". It has to fit over the map.
@export var title: String = ""

## How to do it, and with which keys.
@export_multiline var detail: String = ""

## Two or three short lines for the CommsPanel, in the voice of the speaker; see
## scripts/help/CLAUDE.md. Nothing that has to be known may only be in here.
@export var lines: PackedStringArray = []

## Notices that it is done.
@export var check: TutorialCheck = null

## An arrow leads to the button of this building, unit, technology or improvement. May be null.
@export var points_to: EntityData = null
