## BuildHistory — takes back what the player placed or demolished, and does it again.
## Created by main.gd and added as a scene child (NOT an autoload). It works while the
## game is paused; only its clock waits.
##
## Undoing a placement removes the buildings for their full cost, and undoing a removal
## pays for them and puts them back. Each is the opposite of the other, so an undone
## step goes on the redo list as it is.
class_name BuildHistory
extends Node

## Steps that are remembered.
const MAX_STEPS: int = 100

## Seconds of game time in which a removed building comes back as it was. Later,
## workers have to build it again.
const FRESH_TIME: float = 10.0


## A building the player placed. It stays the same through removing and putting back,
## while its node does not.
class Entry:
	## What it was placed as.
	var first_level: BuildingData
	## The level it had when it was last removed.
	var data: BuildingData
	## The improvements it had then, as Improvements.levels_of gives them.
	var improvements: Dictionary = {}
	var kills: int = 0
	## The standing node, or null while the building is gone.
	var node: Node3D = null
	## What it was like when it was last removed.
	var cell: Vector2i
	var facing: int = 0
	var progress: float = 0.0
	## Negative if it was not finished.
	var health: float = -1.0
	var is_lowered: bool = false
	var removed_at: float = 0.0
	## For a building that trains units: its flag, and the id its units know it by.
	var rally: Variant = null
	var trainer_id: int = 0
	## For a building that sends things to orbit: what it keeps sending.
	var schedule: Array = []

	## Its level now, or the one it comes back with.
	func level() -> BuildingData:
		return data if node == null else node.get_meta("building_data")

	## What it has cost, or costs to put back.
	func price() -> Dictionary:
		return Economy.sum(
			first_level.cost_up_to(level()),
			Improvements.price_of(improvements if node == null else Improvements.levels_of(node))
		)


## One thing the player did: a click, a whole line of walls, or a removal.
class Step:
	var entries: Array[Entry] = []
	var is_removal: bool = false
	## For a building put on top of another, such as a tower on a wall: what carries it, and
	## what was put there. Otherwise null.
	var below: BuildingData = null
	var mounted: BuildingData = null


# Injected by main.gd before add_child.
var placer: BuildingPlacer = null
var construction: Construction = null
var training: Training = null
var unit_manager: UnitManager = null
var forestry: Forestry = null
## Set right after it is made, which is later.
var orbit: Orbit = null

var _undo: Array[Step] = []
var _redo: Array[Step] = []
var _entries: Dictionary = {}     # standing node -> Entry
var _returning: Dictionary = {}   # node put back but not yet finished -> Entry
var _clock: float = 0.0
## True while undoing or redoing, which must not be recorded as something new.
var _is_replaying: bool = false
## What is being removed right now, to be taken back in one go.
var _removal: Step = null


func _ready() -> void:
	placer.plan_placed.connect(_on_plan_placed)
	placer.building_mounted.connect(_on_building_mounted)
	placer.building_removing.connect(_on_building_removing)
	placer.removal_finished.connect(_on_removal_finished)
	BuildGrid.building_registered.connect(_on_building_registered)
	BuildGrid.building_destroyed.connect(func(node: Node3D, _data: BuildingData) -> void:
		if _entries.has(node):
			_entries[node].node = null
			_entries.erase(node))


func _process(delta: float) -> void:
	_clock += delta


## Take back the last step. Returns whether it worked, and a sentence for the player.
func undo() -> Array:
	return _replay(true)


## Do the last undone step again. Returns the same as undo.
func redo() -> Array:
	return _replay(false)


func _replay(is_undo: bool) -> Array:
	var from := _undo if is_undo else _redo
	var to := _redo if is_undo else _undo
	while not from.is_empty():
		var step: Step = from.back()
		if step.mounted != null:
			var result := _replay_mount(step, is_undo)
			if result.is_empty():
				from.pop_back()   # one of them is gone
				continue
			if result[0]:
				from.pop_back()
				to.append(step)
			return result
		# Undoing removes what was placed. Redoing a placement puts it back.
		var puts_back := step.is_removal == is_undo
		if not puts_back:
			# Leave out what the enemies destroyed since.
			step.entries = step.entries.filter(func(entry: Entry) -> bool: return entry.node != null)
			if step.entries.is_empty():
				from.pop_back()
				continue
		elif _problem(step) != "":
			return [false, _problem(step)]
		var cost := _cost_of(step)
		_is_replaying = true
		for entry: Entry in step.entries:
			if puts_back:
				_put_back(entry)
			else:
				placer.remove([entry.node])
		_is_replaying = false
		if puts_back:
			Economy.try_spend(cost)
		from.pop_back()
		to.append(step)
		return [true, "%s: %s %s. %s %s." % [
			"Undone" if is_undo else "Redone", _describe(step), "put back" if puts_back else "removed",
			"Paid" if puts_back else "Returned", Economy.describe(cost)
		]]
	return [false, "Nothing to %s." % ("undo" if is_undo else "redo")]


## Take a building off what carries it, or put it there again. Returns the same as undo, or
## nothing if there is nothing left to do.
func _replay_mount(step: Step, is_undo: bool) -> Array:
	var node := step.entries[0].node
	if node == null:
		return []
	if is_undo:
		var refund := placer.unmount(node, step.below, step.mounted)
		if refund.is_empty():
			return []
		return [true, "Undone: %s taken off the %s. Returned %s." % [
			step.mounted.display_name, step.below.display_name, Economy.describe(refund)
		]]
	if step.mounted not in (node.get_meta("building_data") as BuildingData).can_carry:
		return []
	_is_replaying = true
	var refusal := placer.mount(node, step.mounted, BuildGrid.facing_of(node))
	_is_replaying = false
	if refusal != "":
		return [false, refusal]
	return [true, "Redone: %s put on the %s. Paid %s." % [
		step.mounted.display_name, step.below.display_name, Economy.describe(step.mounted.cost)
	]]


## Why the buildings of a step can't be put back, or "". It is all or nothing. The building
## area doesn't matter, because they were in it when they were placed.
func _problem(step: Step) -> String:
	for entry: Entry in step.entries:
		if not BuildGrid.can_place(entry.cell, entry.data.turned(entry.facing), entry.data):
			return "Can't put the %s back. Something is in the way." % entry.data.display_name
	var missing := Economy.missing(_cost_of(step))
	if not missing.is_empty():
		return "Not enough %s to put back %s." % [" or ".join(missing), _describe(step)]
	var towers := 0
	for entry: Entry in step.entries:
		towers += entry.data.intelligence
	if not Economy.can_think_for(towers):
		return BuildingPlacer.NO_INTELLIGENCE
	return ""


func _cost_of(step: Step) -> Dictionary:
	var total: Dictionary = {}
	for entry: Entry in step.entries:
		total = Economy.sum(total, entry.price())
	return total


func _describe(step: Step) -> String:
	var title := step.entries[0].level().display_name
	for entry: Entry in step.entries:
		if entry.level() != step.entries[0].level():
			return "%d buildings" % step.entries.size()
	return title if step.entries.size() == 1 else "%d x %s" % [step.entries.size(), title]


## Put a building back as a site. One that was finished has all its work done, so it
## stands again as soon as time goes on.
func _put_back(entry: Entry) -> void:
	entry.node = placer.put_site(entry.data, entry.cell, entry.facing, entry.first_level)
	KillCount.of_building(entry.node).kills = entry.kills
	if not entry.improvements.is_empty():
		Improvements.set_levels(entry.node, entry.improvements)
	_entries[entry.node] = entry
	_returning[entry.node] = entry
	if _clock - entry.removed_at <= FRESH_TIME:
		construction.set_progress(entry.node, entry.progress)
	else:
		entry.health = -1.0


func _record(step: Step) -> void:
	_undo.append(step)
	if _undo.size() > MAX_STEPS:
		_undo.pop_front()
	_redo.clear()


func _on_plan_placed(nodes: Array[Node3D]) -> void:
	var step := Step.new()
	for node: Node3D in nodes:
		var entry := Entry.new()
		entry.first_level = node.get_meta("building_data")
		entry.data = entry.first_level
		entry.node = node
		_entries[node] = entry
		step.entries.append(entry)
	_record(step)


func _on_building_mounted(node: Node3D, below: BuildingData, data: BuildingData) -> void:
	# What wasn't placed by the player has no entry.
	if _is_replaying or not _entries.has(node):
		return
	var step := Step.new()
	step.entries.append(_entries[node])
	step.below = below
	step.mounted = data
	_record(step)


## The player or a replay is about to remove a building.
func _on_building_removing(node: Node3D) -> void:
	var entry: Entry = _entries.get(node)
	if entry == null:
		return
	entry.data = node.get_meta("building_data")
	entry.improvements = Improvements.levels_of(node)
	entry.kills = KillCount.of_building(node).kills
	# A walking building may no longer be where it was placed.
	entry.facing = BuildGrid.facing_of(node)
	entry.cell = BuildGrid.footprint_at(node.position, BuildGrid.size_of(node)).position
	entry.progress = construction.progress_of(node)
	entry.removed_at = _clock
	if not BuildGrid.is_site(node):
		entry.is_lowered = BuildGrid.is_lowered(node)
		entry.health = BuildGrid.get_health(node)
		entry.schedule = orbit.schedule_of(node).duplicate()
		if TrainAbility.of(entry.data) != null:
			entry.rally = training.rally_of(node)
			entry.trainer_id = node.get_instance_id()
	elif not _returning.has(node):
		entry.health = -1.0
	entry.node = null
	_entries.erase(node)
	_returning.erase(node)
	if not _is_replaying:
		if _removal == null:
			_removal = Step.new()
			_removal.is_removal = true
		_removal.entries.append(entry)


func _on_removal_finished() -> void:
	if _removal != null:
		_record(_removal)
		_removal = null


## A building that was put back is finished: give it what it had before.
func _on_building_registered(node: Node3D, _data: BuildingData, _cell: Vector2i) -> void:
	var entry: Entry = _returning.get(node)
	if entry == null:
		return
	_returning.erase(node)
	if entry.health > 0.0:
		BuildGrid.restore_health(node, entry.health)
	if entry.is_lowered:
		BuildingLook.of(node).show_lowered(1.0)
		BuildGrid.set_lowered([node], true)
	orbit.set_schedule(node, entry.schedule)
	if entry.rally != null:
		unit_manager.change_trainer(entry.trainer_id, node)
		training.set_rally(node, entry.rally)
		forestry.change_trainer(entry.trainer_id, node)
