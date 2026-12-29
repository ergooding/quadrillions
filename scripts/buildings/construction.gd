## Construction — has workers put up the buildings the player has placed, and repair those that
## Repairs says are to be repaired.
## Created by main.gd and added as a scene child (NOT an autoload).
##
## A placed building starts out as a site: paid for and reserved on BuildGrid, but
## off the grid. It blocks nobody, can't be attacked and does nothing. Free workers
## go to sites by themselves, or to the one closest to where the player sends them. Workers
## told to stop or hold take no work. Once the work is done, the same node becomes a
## building like any other.
class_name Construction
extends Node

## Seconds between two looks for work.
const THINK_INTERVAL: float = 0.25

## Sites a worker checks for a way there each time it looks for work.
const SITES_TRIED: int = 4

## Seconds before a worker tries a site again that it couldn't get to.
const SKIP_TIME: float = 2.0

## How far from where it was sent a site counts as being there, in world units.
const NEARBY: float = 8.0


## A building that is not finished, or is to be repaired.
class Site:
	var building: Node3D
	var data: BuildingData
	var cell: Vector2i
	## Seconds of work done so far.
	var done: float = 0.0
	## Then Repairs says when it is done, and takes it off the list.
	var is_repair: bool = false

	func is_done() -> bool:
		return not is_repair and done >= data.build_time


# Injected by main.gd before add_child.
var unit_manager: UnitManager = null
var placer: BuildingPlacer = null
var repairs: Repairs = null

var _sites: Dictionary = {}   # building node -> Site, oldest first
var _repairs: Dictionary = {} # the same for buildings that are to be repaired
var _jobs: Dictionary = {}    # PlayerUnit -> Site
var _skipped: Dictionary = {} # PlayerUnit -> {Site: seconds left}
var _think_left: float = 0.0


func _ready() -> void:
	BuildGrid.site_added.connect(_on_site_added)
	BuildGrid.site_removed.connect(_on_site_removed)
	BuildGrid.site_changed.connect(_on_site_changed)
	NavManager.navmesh_updated.connect(func() -> void: _skipped.clear())
	repairs.started.connect(_on_repair_started)
	repairs.ended.connect(_on_repair_ended)


func _physics_process(delta: float) -> void:
	for worker: PlayerUnit in _jobs.keys():
		if not _jobs.has(worker):
			continue   # another one has just finished it
		if worker.is_alive():
			_work(worker, delta)
		else:
			_jobs.erase(worker)
	for site: Site in _sites.values():
		if site.is_done() and BuildGrid.is_site_clear(site.building):
			_finish(site)
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = THINK_INTERVAL
		_hand_out_work()


# ---------------------------------------------------------------------------
# Public queries
# ---------------------------------------------------------------------------

func worker_count() -> int:
	var count := 0
	for unit: PlayerUnit in unit_manager.units:
		if BuildAbility.of(unit.data) != null:
			count += 1
	return count


## The workers that stand around with nothing to do.
func idle_workers() -> Array[PlayerUnit]:
	return unit_manager.units.filter(func(unit: PlayerUnit) -> bool:
		return (
			BuildAbility.of(unit.data) != null and unit.is_alive() and not unit.is_under_way
			and unit.queued.is_empty() and not _jobs.has(unit)
		))


## True if any worker would take work, now or once it gets where it was sent.
func has_willing_worker() -> bool:
	return unit_manager.units.any(func(unit: PlayerUnit) -> bool:
		return not unit.is_off_duty and BuildAbility.of(unit.data) != null)


## The type of building a worker is busy with, or null.
func job_of(worker: PlayerUnit) -> BuildingData:
	var site: Site = _jobs.get(worker)
	return null if site == null else site.data


## True if a worker repairs, or is on its way to.
func is_repairer(worker: PlayerUnit) -> bool:
	var site: Site = _jobs.get(worker)
	return site != null and site.is_repair


## How far along a site is, from 0 to 1.
func progress_of(building: Node3D) -> float:
	var site: Site = _sites.get(building)
	return 1.0 if site == null else clampf(site.done / site.data.build_time, 0.0, 1.0)


## Set how far along a site is, from 0 to 1. At 1 it is finished as soon as time goes on.
func set_progress(building: Node3D, fraction: float) -> void:
	var site: Site = _sites[building]
	site.done = site.data.build_time * fraction
	placer.show_progress(building, fraction)


## Finish every site now, without workers and also while paused. For DebugMode.
## One that something stands on waits until that is gone.
func finish_all() -> void:
	for site: Site in _sites.values():
		site.done = site.data.build_time
		if BuildGrid.is_site_clear(site.building):
			_finish(site)


## How many workers are at a site or on their way there.
func workers_on(building: Node3D) -> int:
	return _jobs.values().count(_sites.get(building, _repairs.get(building)))


## The sites, as the buildings they will be.
func planned() -> Array[PlannedBuilding]:
	var result: Array[PlannedBuilding] = []
	for site: Site in _sites.values():
		result.append(PlannedBuilding.new(
			site.data, site.cell, PlannedBuilding.Status.OK, BuildGrid.facing_of(site.building)))
	return result


## Put workers on the site closest to where they have been sent, if there is one
## nearby. Otherwise they walk there first, and then look for work like any other.
## Returns the site of the first one that got work, or null.
func order(workers: Array[PlayerUnit], at: Vector3) -> Node3D:
	var nearby: Array[Site] = []
	for site: Site in _sites.values() + _repairs.values():
		if not site.is_done() and _is_nearby(site, at):
			nearby.append(site)
	nearby.sort_custom(func(a: Site, b: Site) -> bool:
		return (
			BuildGrid.distance_to_building(a.building, at)
			< BuildGrid.distance_to_building(b.building, at)
		))
	var result: Node3D = null
	for worker: PlayerUnit in workers:
		_jobs.erase(worker)
		_skipped.erase(worker)
		if _take_first(worker, nearby) and result == null:
			result = _jobs[worker].building
	return result


## Take workers off their job, because the player ordered something else.
func dismiss(workers: Array[PlayerUnit]) -> void:
	for worker: PlayerUnit in workers:
		_jobs.erase(worker)
		_skipped.erase(worker)


# ---------------------------------------------------------------------------
# Working
# ---------------------------------------------------------------------------

func _work(worker: PlayerUnit, delta: float) -> void:
	var site: Site = _jobs[worker]
	var skill := BuildAbility.of(worker.data)
	if BuildGrid.distance_to_building(site.building, worker.position) <= skill.reach:
		unit_manager.hold(worker)
		worker.mover.face(site.building.position - worker.position)
		worker.show_work()
		var done := skill.power * Progress.factor(StatBonus.Stat.BUILD_SPEED) * delta
		if site.is_repair:
			repairs.work(site.building, done)
			return
		site.done = minf(site.done + done, site.data.build_time)
		placer.show_progress(site.building, progress_of(site.building))
		if site.is_done() and not BuildGrid.is_site_clear(site.building):
			_give_up(worker)   # something stands there; it is finished once that is gone
	elif not worker.needs_path and not worker.mover.is_walking():
		_give_up(worker)   # the way was closed


func _give_up(worker: PlayerUnit) -> void:
	_skip(worker, _jobs[worker])
	_jobs.erase(worker)
	unit_manager.release(worker)


func _finish(site: Site) -> void:
	# This also ends the jobs of its workers; see _on_site_removed.
	BuildGrid.finish_site(site.building)
	_think_left = 0.0


## Give every worker without a job the site with the fewest workers, and among
## those the nearest one. One that the player has sent somewhere first does the work
## there, and then goes to whatever is nearest.
func _hand_out_work() -> void:
	for worker: PlayerUnit in _skipped.keys():
		var skips: Dictionary = _skipped[worker]
		for site: Site in skips.keys():
			skips[site] -= THINK_INTERVAL
			if skips[site] <= 0.0:
				skips.erase(site)
		if skips.is_empty() or not worker.is_alive():
			_skipped.erase(worker)
	if _sites.is_empty() and _repairs.is_empty():
		return
	for worker: PlayerUnit in unit_manager.units:
		if (
			worker.takes_work() and not _jobs.has(worker)
			and BuildAbility.of(worker.data) != null
		):
			_find_job(worker)


func _find_job(worker: PlayerUnit) -> void:
	var skips: Dictionary = _skipped.get(worker, {})
	var crowds: Dictionary = {}
	for site: Site in _jobs.values():
		crowds[site] = crowds.get(site, 0) + 1
	var open: Array[Site] = []
	for site: Site in _sites.values() + _repairs.values():
		if not site.is_done() and not skips.has(site):
			open.append(site)
	open.sort_custom(func(a: Site, b: Site) -> bool:
		if worker.was_sent:
			var is_a_nearby := _is_nearby(a, worker.post)
			if is_a_nearby != _is_nearby(b, worker.post):
				return is_a_nearby
			if not is_a_nearby:
				return (
					worker.position.distance_squared_to(a.building.position)
					< worker.position.distance_squared_to(b.building.position)
				)
		var crowd_a: int = crowds.get(a, 0)
		var crowd_b: int = crowds.get(b, 0)
		if crowd_a != crowd_b:
			return crowd_a < crowd_b
		return (
			worker.position.distance_squared_to(a.building.position)
			< worker.position.distance_squared_to(b.building.position)
		))
	_take_first(worker, open)


## Give a worker the first of these sites that it can get to.
func _take_first(worker: PlayerUnit, sites: Array[Site]) -> bool:
	for site: Site in sites.slice(0, SITES_TRIED):
		if _can_get_to(worker, site):
			_jobs[worker] = site
			unit_manager.send(worker, site.building.position)
			return true
		_skip(worker, site)
	return false


func _is_nearby(site: Site, at: Vector3) -> bool:
	return BuildGrid.distance_to_building(site.building, at) <= NEARBY


func _can_get_to(worker: PlayerUnit, site: Site) -> bool:
	var reach := BuildAbility.of(worker.data).reach
	if BuildGrid.distance_to_building(site.building, worker.position) <= reach:
		return true
	if not NavManager.may_reach(
			worker.position, BuildGrid.footprint_of(site.building), reach, worker.travel):
		return false
	var end := unit_manager.end_of_way(worker, site.building.position)
	return BuildGrid.distance_to_building(site.building, end) <= reach


func _skip(worker: PlayerUnit, site: Site) -> void:
	if not _skipped.has(worker):
		_skipped[worker] = {}
	_skipped[worker][site] = SKIP_TIME


func _on_site_added(building: Node3D, data: BuildingData, cell: Vector2i) -> void:
	var site := Site.new()
	site.building = building
	site.data = data
	site.cell = cell
	_sites[building] = site
	placer.show_progress(building, 0.0)


## The work done so far counts for the other building too.
func _on_site_changed(building: Node3D, data: BuildingData) -> void:
	var site: Site = _sites[building]
	site.data = data
	site.done = minf(site.done, data.build_time)
	placer.show_progress(building, progress_of(building))


## The site was finished or cancelled.
func _on_site_removed(building: Node3D) -> void:
	var site: Site = _sites.get(building)
	_sites.erase(building)
	_end_jobs(site)


func _end_jobs(site: Site) -> void:
	for worker: PlayerUnit in _jobs.keys():
		if _jobs[worker] == site:
			_jobs.erase(worker)
			unit_manager.release(worker)


func _on_repair_started(building: Node3D) -> void:
	var site := Site.new()
	site.building = building
	site.data = building.get_meta("building_data")
	site.is_repair = true
	_repairs[building] = site


func _on_repair_ended(building: Node3D) -> void:
	var site: Site = _repairs.get(building)
	_repairs.erase(building)
	_end_jobs(site)


# ---------------------------------------------------------------------------
# Saving
# ---------------------------------------------------------------------------

## Repairs saves what is under repair.
func save(links: SaveLinks) -> Dictionary:
	var done: Dictionary = {}
	for site: Site in _sites.values():
		done[links.number_of(site.building)] = site.done
	var jobs: Dictionary = {}
	for worker: PlayerUnit in _jobs:
		if links.number_of(worker) != SaveLinks.NONE:
			jobs[links.number_of(worker)] = links.number_of((_jobs[worker] as Site).building)
	return {"done": done, "jobs": jobs}


## Call it after Repairs has said what is to be repaired.
func restore(saved: Dictionary, links: SaveLinks) -> void:
	for number: int in saved["done"]:
		var site: Site = _sites[links.building(number)]
		site.done = saved["done"][number]
		placer.show_progress(site.building, progress_of(site.building))
	for number: int in saved["jobs"]:
		var building := links.building(saved["jobs"][number])
		_jobs[links.unit(number)] = _sites.get(building, _repairs.get(building))
