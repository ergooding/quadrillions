## RunSetup — everything that is decided before a run: the world, the mission, and what the
## faction gives along. GameRun hands it to main.gd.
class_name RunSetup
extends RefCounted

const SKIRMISH_WORLD: String = "res://resources/world_types/verdant.tres"
const SKIRMISH_MISSION: String = "res://resources/mission_data/skirmish.tres"
const EXPLORATION_MISSION: String = "res://resources/mission_data/exploration.tres"

var title: String = "Skirmish"
var world_type: WorldType = null
## Who the natives are, or null to let the seed of the map pick.
var civilization: Civilization = null
var mission: MissionData = null
## 0 for a new map.
var run_seed: int = 0
## The strength of the natives. 1 is normal.
var danger: float = 1.0
## Comes on top of what the map starts with.
var cargo: Dictionary = {}
## What is in orbit; see Orbit.
var stockpile: Dictionary = {}
var assets: Array[FactionAsset] = []
## True if the player picks where the Town Hall lands. Otherwise it stands in the middle of the
## map from the start, as when main.tscn is run on its own, for tests.
var picks_landing: bool = false
## True if it belongs to the campaign, which then hears how it ended.
var is_expedition: bool = false
## True if the world is held already, and the natives want it back.
var is_defense: bool = false


## A run on its own, with one of the missions above. That decides the mode.
static func skirmish(p_seed: int, mission_path: String = SKIRMISH_MISSION) -> RunSetup:
	var result := RunSetup.new()
	result.world_type = load(SKIRMISH_WORLD) as WorldType
	result.mission = load(mission_path) as MissionData
	result.title = result.mission.mode.display_name
	result.run_seed = p_seed
	return result
