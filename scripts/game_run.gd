## GameRun — starts runs and leaves them, from the menu or from within a run.
## The autoloads outlive the scenes, so they are cleared here in between.
class_name GameRun
extends RefCounted

const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const GAME_SCENE: String = "res://scenes/main.tscn"

## True if the current or next run is in debug mode. See DebugMode.
static var is_debug: bool = false


## Start a run on the map with a seed, or on a new one if it is 0.
static func start(tree: SceneTree, run_seed: int, debug: bool) -> void:
	is_debug = debug
	Terrain.next_seed = run_seed
	_change_scene(tree, GAME_SCENE)


## Start over in the same mode.
static func restart(tree: SceneTree, run_seed: int) -> void:
	start(tree, run_seed, is_debug)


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
