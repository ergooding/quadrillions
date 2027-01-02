## RunSetup — everything that is decided before a run: the world, the mission, and what the
## faction gives along. GameRun hands it to main.gd.
class_name RunSetup
extends RefCounted

const SKIRMISH_WORLD: String = "res://resources/world_types/verdant.tres"
const SKIRMISH_MISSION: String = "res://resources/mission_data/skirmish.tres"
const EXPLORATION_MISSION: String = "res://resources/mission_data/exploration.tres"

const SAVED: Array[StringName] = [
	&"title", &"run_seed", &"danger", &"guards", &"shipping", &"settlements", &"cargo", &"stockpile", &"is_expedition", &"is_defense",
	&"is_lesson",
]

var title: String = "Skirmish"
var world_type: WorldType = null
## Who the natives are, or null to let the seed of the map pick.
var civilization: Civilization = null
var mission: MissionData = null
## 0 for a new map.
var run_seed: int = 0
## The strength of the natives. 1 is normal.
var danger: float = 1.0
## How many guards settlements let out, as a share of what their buildings say. Everybody else goes
## by the danger.
var guards: float = 1.0
## How much of what the mission wants in orbit is asked for. 1 is all of it.
var shipping: float = 1.0
## How many settlements they have, or 0 for as many as the map has good spots for.
var settlements: int = 0
## Comes on top of what the map starts with.
var cargo: Dictionary = {}
## What is in orbit; see Orbit.
var stockpile: Dictionary = {}
var assets: Array[FactionAsset] = []
## The technologies that the faction has kept from other worlds.
var kept: Array[TechData] = []
## True if the player picks where the Town Hall lands. Otherwise it stands in the middle of the
## map from the start, as when main.tscn is run on its own, for tests.
var picks_landing: bool = false
## True if it belongs to the campaign, which then hears how it ended.
var is_expedition: bool = false
## True if the world is held already, and the natives want it back.
var is_defense: bool = false
## True if the tutorial of the mission goes with it.
var is_lesson: bool = false


## A run on its own, with one of the missions above. That decides the mode.
static func skirmish(p_seed: int, mission_path: String = SKIRMISH_MISSION) -> RunSetup:
	var result := RunSetup.new()
	result.world_type = load(SKIRMISH_WORLD) as WorldType
	result.mission = load(mission_path) as MissionData
	result.title = result.mission.mode.display_name
	result.run_seed = p_seed
	return result


## What the quartermaster teaches in this run, or null.
func tutorial() -> TutorialData:
	return mission.tutorial if is_lesson else null


func save() -> Dictionary:
	var result := SaveLinks.pick(self, SAVED)
	result.merge({
		"world_type": SaveLinks.path_of(world_type), "civilization": SaveLinks.path_of(civilization),
		"mission": SaveLinks.path_of(mission),
		"assets": SaveLinks.paths_of(assets.map(
			func(asset: FactionAsset) -> FactionAsset: return asset.original())),
		"kept": SaveLinks.paths_of(kept),
		"picks": assets.map(func(asset: FactionAsset) -> int: return asset.picks),
	})
	return result


static func restored(saved: Dictionary) -> RunSetup:
	var result := RunSetup.new()
	SaveLinks.put(result, SAVED, saved)
	result.world_type = SaveLinks.data_at(saved["world_type"]) as WorldType
	result.civilization = SaveLinks.data_at(saved["civilization"]) as Civilization
	result.mission = SaveLinks.data_at(saved["mission"]) as MissionData
	# Older saved games are from when every doctrine could be picked once.
	var picks: Array = saved.get("picks", [])
	for i: int in range(saved["assets"].size()):
		var asset := SaveLinks.data_at(saved["assets"][i]) as FactionAsset
		if asset != null:   # it may have left the game since
			result.assets.append(asset.at_pick(picks[i] if i < picks.size() else 1))
	for tech: TechData in SaveLinks.all_at(saved.get("kept", [])):
		if tech != null:
			result.kept.append(tech)
	return result
