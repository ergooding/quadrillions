# Phase 3 Build Notes — Tower Combat + Win/Lose + Wave HUD

## What was built

1. **Tower combat** (`TowerSystem`): physics-frame loop detects nearest living unit within
   each tower's `attack_range`, ticks cooldowns per `attack_interval`, calls
   `HordeManager.damage_unit()` to reduce HP, and spawns a short-lived yellow box-beam
   (freed via Tween after 0.08 s) as muzzle feedback. Tower data (range 8.0, damage 4.0,
   interval 0.8) added to `tower.tres`. TowerSystem receives the `BuildingPlacer` instance
   from main.gd so it can connect its signals — the placer is NOT an autoload.

2. **Kill / alive counters**: `HordeManager` gained `signal unit_killed` (emitted in
   `damage_unit` on death), `damage_unit(unit, amount)` public method (TowerSystem uses
   this exclusively), and `alive_count() -> int`. `get_wave_spawner() -> WaveSpawner` also
   added so external systems can read wave state without accessing private fields.

3. **Win/lose overlay** (`GameOverScreen`): CanvasLayer with semi-transparent dim,
   VICTORY (green) / DEFEAT (red) title, subtitle with waves survived + kills, and a
   Restart button. The layer is set to `PROCESS_MODE_WHEN_PAUSED`; `get_tree().paused = true`
   on show. `main.gd` now calls `show_victory()` / `show_defeat()` instead of the Phase 2
   HUD hint stubs.

4. **Autoload resets for Restart**:
   - `Economy.reset()` — stops/frees all gatherer timers, clears dict, restores
     `STARTING_SUPPLY`, emits `supply_changed`.
   - `BuildGrid.reset()` — clears `_occupied`, `_unique_placed`, `_health`.
   - `NavManager.reset()` — disconnects `bake_finished` from old region (guard:
     `is_connected` check), nulls `nav_region`, resets `_bake_pending`. The fresh
     scene's `NavManager.register_nav_region()` reconnects.
   Restart calls all three resets THEN unpauses THEN calls `reload_current_scene()`.

5. **Wave HUD** (extended `hud.gd`):
   - Top-center: "Wave N in MM:SS" countdown / "Wave N — X zombies incoming" /
     "FINAL WAVE" label. Updated every 0.25 s via a `Timer`.
   - Top-right: "Alive: X   Killed: Y" — kill count updated immediately on each
     `unit_killed` signal; alive count polled at 4 Hz.
   - Top-center under wave: "Town Hall: X / 250" — updated immediately via
     `BuildGrid.building_damaged` signal, plus polled as a fallback.
   - `setup_horde_refs(horde_mgr, spawner, th_node, th_data)` called from main.gd
     after all systems are ready.

## Files changed

### Modified
- `scripts/buildings/building_data.gd` — Added `attack_range`, `attack_damage`,
  `attack_interval` export fields (all default 0 / 1.0 so existing buildings unaffected).
- `scripts/buildings/build_grid.gd` — Added `building_damaged(node, hp)` signal (emitted
  on surviving hits); `get_health(node) -> float`; `reset()` for scene reload.
- `scripts/hordes/horde_manager.gd` — Added `signal unit_killed`; `damage_unit()`;
  `alive_count()`; `get_wave_spawner()`.
- `scripts/hordes/wave_spawner.gd` — Added public accessors: `time_to_next_wave()`,
  `current_wave_index()`, `is_done()`, `current_wave_size()`.
- `scripts/economy/economy.gd` — Added `reset()`.
- `scripts/navigation/nav_manager.gd` — Added `reset()` with `is_connected` guard.
- `scripts/ui/hud.gd` — Extended with wave label, Town Hall HP label, alive/killed label,
  poll Timer, `setup_horde_refs()`, and three new signal handlers.
- `scripts/main.gd` — Added `_tower_system`, `_game_over_screen` fields;
  `_build_tower_system()`, `_build_game_over_screen()`, `_setup_hud_horde_refs()` methods;
  replaced HUD-hint win/defeat with overlay calls; passes `_placer` to TowerSystem.
- `resources/building_data/tower.tres` — Added `attack_range = 8.0`, `attack_damage = 4.0`,
  `attack_interval = 0.8`.

### Added
- `scripts/buildings/tower_system.gd` — New file, `class_name TowerSystem extends Node`.
- `scripts/ui/game_over_screen.gd` — New file, `class_name GameOverScreen extends CanvasLayer`.

## Restart / reset flow

1. Player clicks Restart while `get_tree().paused = true`.
2. `GameOverScreen._on_restart_pressed()` calls:
   - `Economy.reset()` — supply back to 20, gatherer timers freed.
   - `BuildGrid.reset()` — occupancy/health dicts cleared.
   - `NavManager.reset()` — bake_finished disconnected, nav_region nulled.
3. `get_tree().paused = false` — must happen before reload or the fresh scene starts paused.
4. `get_tree().reload_current_scene()` — tears down and re-creates the main scene.
5. Fresh scene's `_ready()` re-registers autoloads and bakes a new navmesh.

Signal connections FROM autoloads TO freed scene nodes: Godot 4 cleans up connections
automatically when the emitting object is freed — but autoloads survive. The connections
made by the fresh scene to autoload signals (e.g. `Economy.supply_changed.connect(...)`)
are new connections on new nodes and do not collide with the previous run. NavManager's
`reset()` guards against double-connect by calling `is_connected` before `disconnect`.

## Reviewer fixes applied after Phase 3 (read before extending)

6. **Anchored HUD labels were positioned with `Control.position`** — in Godot 4,
   setting `position` is PARENT-relative and recomputes offsets to land at that
   literal point, defeating the anchors. The hint label (from Phase 1), wave label,
   Town Hall HP label, and unit counter would all render off-screen. Fixed: all
   anchored controls in hud.gd now set `offset_left/right/top/bottom` explicitly.
   **Rule: for any Control with non-zero anchors, set offsets, never `position`.**
   (game_over_screen.gd already did this correctly.)

## API uncertainty list (Phase 3 additions — verify in a live editor)

14. **`Tween.tween_interval(float)`** — Used in TowerSystem for beam lifetime. In Godot 4.x
    `tween_interval` pauses the tween for the given duration. Confirm the method exists on
    `Tween` (vs. needing `tween_callback` + a `Timer`). Alternative: `tween_delay` or just
    a one-shot Timer. The method is documented in Godot 4 but exact name should be verified.

15. **`mi.create_tween()`** — Creates a Tween owned by the MeshInstance3D. Confirm this
    works on a newly-created node that has not yet been added to the scene tree (the beam
    `mi` is added to the scene, then `create_tween` is called after — order is correct here,
    but verify `create_tween` works before the first physics frame).

16. **`Control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`** on a `ColorRect`
    inside a `CanvasLayer` — should size to viewport. If the CanvasLayer has no rect,
    fallback: explicitly set the ColorRect size to `get_viewport().get_visible_rect().size`
    in a deferred call.

17. **`VBoxContainer.alignment = BoxContainer.ALIGNMENT_CENTER`** — `alignment` property
    exists on `BoxContainer` (parent of `VBoxContainer`) in Godot 4.x. Enum constant
    `ALIGNMENT_CENTER` (vs `ALIGN_CENTER` from 3.x). Confirm the enum name.

18. **`Node.PROCESS_MODE_WHEN_PAUSED`** — Setting `process_mode` to this constant on the
    CanvasLayer node should propagate to all children (via PROCESS_MODE_INHERIT default)
    so buttons remain clickable while paused. Verify propagation applies to Button press
    events specifically (input handling may use a separate path from `_process`).

19. **Inner class `TowerEntry` inside `TowerSystem`** — GDScript 4 supports nested classes.
    `TowerEntry.new()` should be callable from within the outer class. Confirm that typed
    dictionaries `Dictionary` (Node3D -> TowerEntry) work with the inner class type, or
    use untyped `Dictionary` (which is what the code uses — this should be fine).

20. **`node.global_position` in `_physics_process`** — The tower node is a child of
    `_buildings_parent`, which is under `NavigationRegion3D`. `global_position` returns the
    world-space position after the full transform chain. Should be correct, but if
    NavigationRegion3D has any non-identity transform it could offset. The existing code
    never applies transforms to nav_region, so this should be safe.

## Suggested next steps beyond M0

1. **Unit health bars** — Second MultiMesh of billboard quads rendered above each unit,
   color-coded by HP fraction. HordeManager already has per-unit `hp` fields.
2. **Tower range indicator** — When hovering a placed tower, draw a circle overlay
   showing its `attack_range`. Can reuse the ghost preview system in BuildingPlacer.
3. **Wave data resource** — Extract `WAVE_SIZES`, `FIRST_WAVE_DELAY`, `BETWEEN_WAVE_INTERVAL`
   from WaveSpawner into a `WaveData.tres` resource for configurable difficulty without
   code changes.
4. **Sound** — Short `AudioStreamPlayer3D` on each tower shot and on unit death.
   WaveSpawner already has a clear signal boundary for wave-start stingers.
5. **Difficulty scaling** — WaveSpawner can read a `WaveData` resource; multiple .tres
   variants (easy/normal/hard) could be selected on a pre-game menu screen.
6. **Multiple spawn points** — WaveSpawner `SPAWN_CELL` is a single constant; extract to
   an array in `WaveData.tres` so hordes can come from multiple map edges simultaneously.
