## NavManager — autoload singleton.
## Holds and manages the single NavigationRegion3D for the map.
## Listens to BuildGrid.buildings_changed and rebakes the navmesh.
## Phase 2 hook: NavigationRegion3D node is accessible via NavManager.nav_region
## so the horde spawner can query NavigationServer3D directly.
extends Node

## Emitted once a navmesh bake fully completes.
## HordeManager listens here — NOT on buildings_changed — because paths must
## only be recomputed after the new navmesh data actually exists.
signal navmesh_updated

## The live NavigationRegion3D node. Set by main.gd after it creates the node.
var nav_region: NavigationRegion3D = null

## Debounce: avoid queuing multiple bakes in the same frame.
var _bake_pending: bool = false

## Set when a bake is requested while another is still running. Godot rejects
## overlapping bakes, so we bake again as soon as the current one finishes.
var _rebake_needed: bool = false


func _ready() -> void:
	# Wait for BuildGrid to be ready (all autoloads initialize in order).
	BuildGrid.buildings_changed.connect(_on_buildings_changed)


## Called by main.gd once it has created and configured the NavigationRegion3D.
## Connects the region's bake_finished signal so we can re-emit navmesh_updated.
func register_nav_region(region: NavigationRegion3D) -> void:
	nav_region = region
	nav_region.bake_finished.connect(_on_bake_finished)


## Trigger a navmesh bake. Debounced to one bake per frame.
func request_bake() -> void:
	if _bake_pending or nav_region == null:
		return
	_bake_pending = true
	# Defer to end of frame so all building nodes are fully in the tree.
	call_deferred("_do_bake")


func _do_bake() -> void:
	_bake_pending = false
	if nav_region == null:
		return
	if nav_region.is_baking():
		_rebake_needed = true
		return
	# bake_navigation_mesh(true) bakes on a background thread (Godot 4.x).
	nav_region.bake_navigation_mesh(true)


func _on_buildings_changed() -> void:
	request_bake()


func _on_bake_finished() -> void:
	if _rebake_needed:
		_rebake_needed = false
		request_bake()
	# The navigation map only picks up the new mesh on a later physics frame.
	# Announcing it sooner lets units path through walls that were just built.
	var baked_region := nav_region
	await get_tree().physics_frame
	await get_tree().physics_frame
	if nav_region == baked_region:
		navmesh_updated.emit()


## Reset for scene reload. Called by GameOverScreen before
## get_tree().reload_current_scene(). Disconnects the bake_finished signal
## from the old nav_region (which will be freed with the scene) and nulls the
## reference. register_nav_region() on the fresh scene will reconnect.
## Guard against double-connect: if nav_region.bake_finished is already
## connected, disconnect before clearing.
func reset() -> void:
	if nav_region != null:
		if nav_region.bake_finished.is_connected(_on_bake_finished):
			nav_region.bake_finished.disconnect(_on_bake_finished)
		nav_region = null
	_bake_pending = false
	_rebake_needed = false
