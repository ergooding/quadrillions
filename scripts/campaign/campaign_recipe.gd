## CampaignRecipe — the rules of a campaign, and everything that can appear in one.
class_name CampaignRecipe
extends Resource

@export_group("Sector")
## Worlds lie in this many rings around the last one, so many in each.
@export var rings: int = 4
@export var worlds_per_ring: int = 3
@export var world_types: Array[WorldType] = []
## The world in the middle. Capturing it wins the campaign.
@export var last_world: WorldType = null
## Takes the place of a world in the outer ring if the player wants a tutorial. Its mission needs
## one.
@export var tutorial_world: WorldType = null
## The fewest and the most settlements on a world of each ring, from the outer one on. The last
## entry is for the last world.
@export var settlements: Array[Vector2i] = []
## Who lives in the outer ring, and on the last world.
@export var first_civilization: Civilization = null
@export var last_civilization: Civilization = null
## Who lives in the rings between them, as mixed as it gets.
@export var civilizations: Array[Civilization] = []

@export_group("Uprisings")
## How likely the natives of a held world rise up after an expedition, for each such world.
## Only one world does at a time.
@export_range(0.0, 1.0) var uprising_chance: float = 0.15
## What it can take to put them down.
@export var uprisings: Array[MissionData] = []

@export_group("Danger")
## What the player picks from for a new campaign, the easiest first, and what is picked at first.
@export var difficulties: Array[Difficulty] = []
@export var default_difficulty: Difficulty = null
## Strength of the natives in the first ring, and how much each further ring and each cycle
## adds.
@export var first_danger: float = 0.8
@export var danger_per_ring: float = 0.22
@export var danger_per_cycle: float = 0.05
## How much of what a mission wants in orbit is asked for on a world of each ring, from the outer
## one on. 1 is all of it. The last entry is for all rings after it.
@export var shipping_by_ring: PackedFloat32Array = [1.0]
## Every lost expedition costs a charter. Without any left the campaign is lost.
@export var charters: int = 3

@export_group("Stockpile")
@export var starting_stock: Dictionary = {}
## How much of each resource an expedition can take along, and in what steps.
@export var cargo_limit: int = 150
@export var cargo_step: int = 50

@export_group("Assets")
@export var infrastructure: Array[FactionAsset] = []
@export var doctrines: Array[FactionAsset] = []
## After capturing a world, the faction picks one of this many doctrines.
@export var doctrines_offered: int = 3
## The small modifiers, of which every doctrine brings some along: so many for a world of each
## ring, from the outer one on.
@export var modifiers: Array[FactionAsset] = []
@export var modifiers_by_ring: PackedInt32Array = [2, 3, 3, 4]


func asset(id: String) -> FactionAsset:
	for candidate: FactionAsset in infrastructure + doctrines + modifiers:
		if candidate.id == id:
			return candidate
	return null


## The one with an id, or the hardest: campaigns from before there was a choice were like that.
func difficulty(id: String) -> Difficulty:
	for candidate: Difficulty in difficulties:
		if candidate.id == id:
			return candidate
	return difficulties.back()


func uprising(id: String) -> MissionData:
	for candidate: MissionData in uprisings:
		if candidate.id == id:
			return candidate
	return null


func world_type(id: String) -> WorldType:
	for candidate: WorldType in world_types:
		if candidate.id == id:
			return candidate
	return last_world
