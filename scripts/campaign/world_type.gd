## WorldType — a kind of rim world: what its land and natives are like, and what it is worth.
class_name WorldType
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var color: Color = Color.WHITE

## How its map is shaped, and what an expedition starts with there.
@export var map_recipe: MapRecipe = null
@export var weather: WeatherRecipe = null
@export var waves: WaveSchedule = null
## The colors of the ground are multiplied by this.
@export var ground_tint: Color = Color.WHITE

## What it brings into the stockpile in every cycle while the faction holds it.
@export var yields: Dictionary = {}

## Missions it can have.
@export var missions: Array[MissionData] = []
