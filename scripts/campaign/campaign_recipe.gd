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
## Who lives in each ring, from the outermost to the last world.
@export var civilizations: Array[Civilization] = []

@export_group("Danger")
## Strength of the natives in the first ring, and how much each further ring and each cycle
## adds.
@export var first_danger: float = 0.8
@export var danger_per_ring: float = 0.22
@export var danger_per_cycle: float = 0.05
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


func asset(id: String) -> FactionAsset:
	for candidate: FactionAsset in infrastructure + doctrines:
		if candidate.id == id:
			return candidate
	return null


func world_type(id: String) -> WorldType:
	for candidate: WorldType in world_types:
		if candidate.id == id:
			return candidate
	return last_world
