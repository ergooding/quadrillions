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

## How strong its natives are compared to others in the same ring.
@export var danger_factor: float = 1.0
## How many settlements they have, or 0 for as many as the campaign says for the ring.
@export var settlements: int = 0

## Missions it can have.
@export var missions: Array[MissionData] = []
