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

## The run that main.gd is to go on with, as it was saved, or empty for a new one. It takes it out.
static var saved: Dictionary = {}
## True if the player started this run. A run that a test or the benchmark starts isn't saved by
## itself.
static var is_played: bool = false


## Start a skirmish on the map with a seed, or on a new one if it is 0.
static func start(
		tree: SceneTree, run_seed: int, debug: bool,
		mission_path: String = RunSetup.SKIRMISH_MISSION) -> void:
	is_debug = debug
	begin(tree, RunSetup.skirmish(run_seed, mission_path))


static func begin(tree: SceneTree, next: RunSetup) -> void:
	setup = next
	setup.picks_landing = true
	saved = {}
	is_played = true
	_change_scene(tree, GAME_SCENE)


## Start a skirmish over in the same mode.
static func restart(tree: SceneTree, run_seed: int) -> void:
	start(tree, run_seed, is_debug, setup.mission.resource_path)


## Go on with a saved game. Returns why that isn't possible, or "". An expedition brings its
## campaign back to when it was saved; see lost_campaign.
static func resume(tree: SceneTree, head: Dictionary) -> String:
	if SavedGames.problem(head) != "":
		return SavedGames.problem(head)
	var run := SavedGames.read(head["path"])
	if run.is_empty():
		return "This saved game is damaged."
	var next := RunSetup.restored(run["setup"])
	if next.world_type == null or next.mission == null:
		return "This saved game needs something that is no longer in the game."
	Campaign.current = null
	if next.is_expedition:
		var campaign := Campaign.from_data(run["campaign"])
		if campaign.is_same_moment(Campaign.load_saved()):
			campaign = Campaign.load_saved()
		else:
			campaign.save()
		Campaign.current = campaign
	is_debug = head["is_debug"]
	setup = next
	saved = run
	is_played = true
	_change_scene(tree, GAME_SCENE)
	return ""


## What loading a saved game would cost the player for good, as a sentence, or "". That is the
## campaign as it is now, if the game belongs to an earlier moment or to another campaign.
static func lost_campaign(head: Dictionary) -> String:
	if not head.get("campaign") is Dictionary or not Campaign.has_saved():
		return ""
	var now := Campaign.load_saved()
	if now == null:
		return "There is a saved campaign that can't be read."
	return "" if Campaign.from_data(head["campaign"]).is_same_moment(now) else now.summary()


## Leave for the campaign's sector. An expedition that isn't over can be gone on with there.
static func open_sector(tree: SceneTree) -> void:
	is_debug = false
	_change_scene(tree, SECTOR_SCENE)


static func open_menu(tree: SceneTree) -> void:
	_change_scene(tree, MENU_SCENE)


static func _change_scene(tree: SceneTree, path: String) -> void:
	Telemetry.leave()
	# This clears stale occupancy, health, resources, income and the nav_region
	# reference before a new scene fills them again.
	Progress.reset()
	Economy.reset()
	BuildGrid.reset()
	NavManager.reset()
	tree.paused = false
	tree.change_scene_to_file(path)
