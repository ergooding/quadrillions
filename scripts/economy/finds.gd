## Finds — lets the player's units take what lies around on the map: whatever has a FindAbility.
## Somebody has to stay beside it for a moment. Then all of it is the player's, and it is gone.
## Created by main.gd and added as a scene child (NOT an autoload).
class_name Finds
extends Node

## Emitted when one comes into sight for the first time, but not for those that showed from
## the start.
signal discovered(cell: Vector2i, thing: SceneryData)
signal taken(cell: Vector2i, thing: SceneryData)

## Seconds between two looks at who is there.
const INTERVAL: float = 0.25

# Set by main.gd before add_child.
var map: MapData = null
var unit_manager: UnitManager = null
var vision: Vision = null

## Cell -> seconds that somebody has been taking it.
var _progress: Dictionary = {}
var _seen: Dictionary = {}   # cell -> true
var _left: float = 0.0
var _has_looked: bool = false


func _ready() -> void:
	for i: int in range(map.scenery.size()):
		var cell := Vector2i(i % BuildGrid.GRID_SIZE, i / BuildGrid.GRID_SIZE)
		if _at(cell) != null:
			_progress[cell] = 0.0
	# Whatever else clears one, such as fire, takes it from everybody.
	Terrain.cleared.connect(func(cells: Array[Vector2i]) -> void:
		for cell: Vector2i in cells:
			_progress.erase(cell))


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left += INTERVAL
	for cell: Vector2i in _progress.keys():
		if vision.has_explored(cell) and not _seen.has(cell):
			_seen[cell] = true
			if _has_looked:
				discovered.emit(cell, map.scenery_at(cell))
		if not _is_somebody_at(cell):
			_progress[cell] = 0.0
			continue
		_progress[cell] += INTERVAL
		if _progress[cell] >= _at(cell).take_time:
			_take(cell)
	_has_looked = true


## The cells of everything that is left to take.
func cells() -> Array:
	return _progress.keys()


## Seconds until it is taken, or -1 if nobody is there.
func time_left(cell: Vector2i) -> float:
	var spent: float = _progress.get(cell, 0.0)
	return _at(cell).take_time - spent if spent > 0.0 else -1.0


func _at(cell: Vector2i) -> FindAbility:
	var thing := map.scenery_at(cell)
	return FindAbility.of(thing) if thing != null else null


func _is_somebody_at(cell: Vector2i) -> bool:
	var at := BuildGrid.cell_to_world_center(cell, Vector2i.ONE)
	var reach := _at(cell).reach
	return unit_manager.units.any(func(unit: PlayerUnit) -> bool:
		return unit.is_alive() and unit.flight == null and unit.distance_to(at) <= reach)


func _take(cell: Vector2i) -> void:
	var thing := map.scenery_at(cell)
	Economy.gain_at(BuildGrid.cell_to_world_center(cell, Vector2i.ONE), FindAbility.of(thing).yields)
	Terrain.clear([cell] as Array[Vector2i])
	taken.emit(cell, thing)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

func save() -> Dictionary:
	return {"progress": _progress, "seen": _seen, "has_looked": _has_looked}


func restore(saved: Dictionary) -> void:
	_progress = saved["progress"]
	_seen = saved["seen"]
	_has_looked = saved["has_looked"]
