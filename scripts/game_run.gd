## GameRun — starts runs and leaves them, from the menu, the sector or within a run.
## The autoloads outlive the scenes, so they are cleared here in between.
class_name GameRun
extends RefCounted

const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const SECTOR_SCENE: String = "res://scenes/sector.tscn"
const GAME_SCENE: String = "res://scenes/main.tscn"

## True if the current or next run is in debug mode. See DebugMode.
static var is_debug: bool = false

## The current or next run. main.gd starts a skirmish if there is none, such as when its
## scene is run on its own.
static var setup: RunSetup = null


## Start a skirmish on the map with a seed, or on a new one if it is 0.
static func start(
		tree: SceneTree, run_seed: int, debug: bool,
		mission_path: String = RunSetup.SKIRMISH_MISSION) -> void:
	is_debug = debug
	begin(tree, RunSetup.skirmish(run_seed, mission_path))


static func begin(tree: SceneTree, next: RunSetup) -> void:
	setup = next
	setup.picks_landing = true
	_change_scene(tree, GAME_SCENE)


## Start a skirmish over in the same mode.
static func restart(tree: SceneTree, run_seed: int) -> void:
	start(tree, run_seed, is_debug, setup.mission.resource_path)


## Leave for the campaign's sector. An expedition that isn't over can be started again there.
static func open_sector(tree: SceneTree) -> void:
	is_debug = false
	_change_scene(tree, SECTOR_SCENE)


static func open_menu(tree: SceneTree) -> void:
	_change_scene(tree, MENU_SCENE)


static func _change_scene(tree: SceneTree, path: String) -> void:
	# This clears stale occupancy, health, resources, income and the nav_region
	# reference before a new scene fills them again.
	Progress.reset()
	Economy.reset()
	BuildGrid.reset()
	NavManager.reset()
	tree.paused = false
	tree.change_scene_to_file(path)
