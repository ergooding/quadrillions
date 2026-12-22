## TowerSystem — manages all placed attack towers.
## Created by main.gd and added as a scene child (NOT an autoload).
## Listens to BuildingPlacer/BuildGrid signals to track live tower nodes.
## Each physics frame: ticks cooldowns, finds nearest unit in range, fires.
class_name TowerSystem
extends Node

# ---------------------------------------------------------------------------
# Inner type: per-tower runtime record
# ---------------------------------------------------------------------------

class TowerEntry:
	var node: Node3D                ## The placed building Node3D.
	var data: BuildingData          ## BuildingData resource (range/damage/interval).
	var cooldown: float = 0.0       ## Seconds remaining until next shot.

const BEAM_COLOR := Color(1.0, 0.9, 0.2)

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------

## Active tower records, keyed by Node3D reference.
var _towers: Dictionary = {}   # Node3D -> TowerEntry

## Cached reference set by main.gd after HordeManager is created.
var horde_manager: HordeManager = null

## Reference to the BuildingPlacer instance set by main.gd before add_child.
## Must be set before _ready() is called (i.e., before add_child in main.gd).
var building_placer: BuildingPlacer = null

## Cached reference to the scene root — used as parent for beam meshes.
## Set by main.gd after _ready finishes.
var beam_parent: Node3D = null


# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	if building_placer == null:
		push_warning("TowerSystem: building_placer reference not set — tower signals unavailable")
	else:
		# Listen for new buildings being placed (filter by attack_damage in handler).
		building_placer.building_placed.connect(_on_building_placed)
		# Listen for buildings removed by the player.
		building_placer.building_removed.connect(_on_building_removed)
	# Listen for buildings destroyed by the horde (same cleanup needed).
	BuildGrid.building_destroyed.connect(_on_building_destroyed)


func _physics_process(delta: float) -> void:
	if horde_manager == null or horde_manager.units.is_empty():
		return

	for node: Node3D in _towers:
		var entry: TowerEntry = _towers[node]
		entry.cooldown -= delta
		if entry.cooldown > 0.0:
			continue

		# Find nearest living unit within range.
		var range_sq: float = entry.data.attack_range * entry.data.attack_range
		var best_unit: HordeUnit = null
		var best_dist_sq: float = INF
		var tower_pos: Vector3 = node.global_position

		for u: HordeUnit in horde_manager.units:
			if u.state == HordeUnit.State.DEAD:
				continue
			var dist_sq: float = tower_pos.distance_squared_to(u.position)
			if dist_sq < range_sq and dist_sq < best_dist_sq:
				best_dist_sq = dist_sq
				best_unit = u

		if best_unit == null:
			continue

		# Fire: reset cooldown, apply damage, spawn beam.
		entry.cooldown = entry.data.attack_interval
		horde_manager.damage_unit(best_unit, entry.data.attack_damage)
		ShotBeam.fire(beam_parent, tower_pos, best_unit.position, BEAM_COLOR)


# ---------------------------------------------------------------------------
# Signal handlers
# ---------------------------------------------------------------------------

func _on_building_placed(node: Node3D, data: BuildingData, _cell: Vector2i) -> void:
	if data.attack_damage <= 0.0:
		return
	var entry := TowerEntry.new()
	entry.node = node
	entry.data = data
	entry.cooldown = 0.0
	_towers[node] = entry


func _on_building_removed(node: Node3D, _data: BuildingData) -> void:
	_towers.erase(node)


func _on_building_destroyed(node: Node3D, _data: BuildingData) -> void:
	_towers.erase(node)
