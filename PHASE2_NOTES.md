# Phase 2 Build Notes — Horde System

## What was built

A full data-driven horde system: unit simulation, navmesh path-following, building damage,
wave scheduling, and MultiMeshInstance3D rendering — all without Godot scene nodes per unit.

## Files changed

### Modified
- `scripts/navigation/nav_manager.gd` — Added `navmesh_updated` signal; `register_nav_region`
  now connects `NavigationRegion3D.bake_finished` and re-emits as `navmesh_updated`.
  HordeManager repathing keys off this, never off `buildings_changed` directly.
- `scripts/buildings/build_grid.gd` — Added `building_destroyed(node, data)` signal;
  `_health` dictionary; typed parameters (`Resource` → `BuildingData`);
  `damage_building(node, amount)` with detach-before-emit pattern (reviewer fix #3);
  `get_unique(id)` public accessor; health initialised in `place_building`;
  health erased in `remove_building`.
- `scripts/buildings/building_data.gd` — Added `@export var max_health: float = 60.0`.
- `scripts/buildings/building_placer.gd` — Connects `BuildGrid.building_destroyed` in
  `_ready`; `_on_building_destroyed` cleans up `_placed_data`, `_placed_cell`,
  and `_hovered_building`.
- `scripts/economy/economy.gd` — Connects `BuildGrid.building_destroyed` to
  `unregister_gatherer` so gatherer timers are cleaned up on horde kills.
- `scripts/hordes/horde_manager.gd` — Full replacement of the Phase 1 stub. See
  architecture section below.
- `scripts/main.gd` — Added `_horde_manager` field; `_build_horde_manager()` method;
  `_win_shown`/`_final_wave_done` flags; wired `wave_started`, `all_waves_completed`,
  `core_destroyed` to HUD hints; `_process` polls win condition.
- `resources/building_data/wall.tres` — Added `max_health = 60.0`.
- `resources/building_data/tower.tres` — Added `max_health = 40.0`.
- `resources/building_data/gatherer.tres` — Added `max_health = 30.0`.
- `resources/building_data/town_hall.tres` — Added `max_health = 250.0`.

### Added
- `scripts/hordes/horde_unit.gd` — `class_name HordeUnit extends RefCounted`.
  Plain data: position, speed (2.5–3.5), hp, path, path_index, state enum
  (MOVING/ATTACKING/DEAD), attack_target, attack_cooldown, lateral_offset, facing.
- `scripts/hordes/wave_spawner.gd` — `class_name WaveSpawner extends Node`.
  M0 hardcoded schedule: first wave at 20s, then every 45s; sizes [8, 15, 25, 40];
  final wave 100 after extra 60s warning gap. Trickle spawn (~3.5 units/s).
  Signals: `wave_started(index, size)`, `all_waves_completed`, `spawn_unit(position)`.

## Horde system architecture

### Data flow
```
WaveSpawner._process → spawn_unit signal
  → HordeManager._on_spawn_unit → new HordeUnit, enqueue repath
HordeManager._physics_process:
  → _process_repath_queue: up to 20 NavigationServer3D.map_get_path calls
  → _update_units: MOVING (path-follow) / ATTACKING (damage tick)
  → _compact_dead_units: remove dead entries
  → _update_multimesh: write Transform3D per live unit to MultiMesh
```

### Path invalidation
NavManager.navmesh_updated → HordeManager._on_navmesh_updated → all living units
enqueued for repath. Staggered: MAX_REPATH_PER_FRAME = 20 queries/frame.

### Partial-path / blocked goal
When a unit exhausts its path but is not within attack range of the Town Hall, it calls
`_find_nearest_building` which scans a 4-cell grid radius around the unit via
`BuildGrid.get_building_at_world`. It then enters ATTACKING state against the nearest
building. When that building dies and `navmesh_updated` fires, it repatches automatically.

### Building death sequence (mandatory pattern from reviewer fix #3)
1. `BuildGrid.damage_building` reduces HP.
2. On zero: `remove_child` detaches node from tree.
3. `buildings_changed.emit()` → NavManager rebakes → `navmesh_updated` fires.
4. `building_destroyed.emit(node, data)` → BuildingPlacer clears dicts; Economy
   unregisters gatherer; HordeManager checks if Town Hall.
5. `node.queue_free()`.

### Rendering
One `MultiMeshInstance3D` created by HordeManager in code, added as a child of
HordeManager itself (which main.gd parents outside the NavigationRegion3D subtree).
`instance_count` = 300 (hard cap, set once). `visible_instance_count` = live unit count.
Basis is constructed so capsules face movement direction (forward = facing vector).
Capsule Y-center is lifted by 0.6 (height / 2) above ground.

### HordeManager is a scene node, NOT an autoload
Created and owned by main.gd, which calls `_build_horde_manager()` after
`_place_town_hall_at_start()`.

## Reviewer fixes applied after Phase 2 (read before extending)

5. **MultiMesh parenting**: the original code parented the MultiMeshInstance3D via
   `get_tree().root.get_child(0)` — but in Godot 4 autoloads are added as children of
   root BEFORE the current scene, so child 0 is the Economy autoload, not the main
   scene. Fixed: the MMI is now a plain `add_child(_mmi)` on HordeManager itself.
   **Never use root child indices to find the main scene; use `get_tree().current_scene`
   if you truly need it.**

## API uncertainty list (Phase 2 additions — verify in a live editor)

8. **`NavigationRegion3D.bake_finished`** — The signal name in Godot 4.3. Phase 1 notes
   confirmed `bake_navigation_mesh(bool)` exists; `bake_finished` is the canonical signal
   name from docs but should be verified. Alternative: `NavigationServer3D` has a
   `map_changed(RID)` signal.

9. **`MultiMesh.visible_instance_count`** — In Godot 4.x this property controls the
   rendered subset (0..instance_count). Confirm the property name hasn't changed to
   `visible_instance_count` from a previous `instance_count` split.

10. **`MultiMesh.TRANSFORM_3D`** — Constant name for 3D transforms in MultiMesh.
    Should be correct for Godot 4.3 but confirm (vs. `TRANSFORM_2D`).

11. **`MultiMeshInstance3D.material_override`** — Inherited from GeometryInstance3D.
    Setting it overrides the surface material for all instances. This is the standard
    approach for uniform-color hordes; confirm it takes precedence over CapsuleMesh
    surface materials in 4.3.

12. **`NavigationServer3D.map_get_path(map_rid, from, to, optimize)`** — The `optimize`
    bool parameter simplifies the returned path. Confirm parameter order and that
    map_get_path returns `PackedVector3Array` (not a Dictionary or Array[Vector3]).

13. **`Node3D.get_meta("building_data")`** — Returns `Variant`; the `as BuildingData`
    cast is safe only if the meta was set with a BuildingData. If the meta doesn't exist
    the function returns null by default (Godot 4 — second arg to get_meta). We guard
    with `if not _health.has(building_node)` above this, but double-check the default
    return of `get_meta` without a default argument.

## What Phase 3 should hook into

- **Win/lose UI**: connect to `HordeManager.core_destroyed` (defeat) and
  `HordeManager.all_waves_completed` + `HordeManager.all_units_dead()` (victory).
  Currently main.gd shows hint text only.
- **Tower combat**: `BuildGrid.building_destroyed` won't fire for towers that shoot —
  towers need their own detection radius. Suggested: add a `tower_attack_range` field
  to BuildingData and a `TowerController` node that fires `damage_unit(unit_index)`
  via HordeManager. HordeManager should expose a method like
  `damage_unit(unit: HordeUnit, amount: float)` that sets hp and marks dead.
- **Unit health bar / feedback**: each unit's `hp` field is available; Phase 3 can
  render a CanvasItem overlay (or a second MultiMesh of quads) above each unit.
- **Kill counter**: connect a counter to the compaction step in HordeManager or add a
  `unit_killed(count: int)` signal there.
- **Difficulty scaling**: WaveSpawner.WAVE_SIZES is a const — extract to a resource
  (`WaveData.tres`) for configurable difficulty.
