# Phase 1 Build Notes

## What was built

A fully code-driven Godot 4.3 city-building prototype. No enemies, no combat — city placement only. The navmesh updates live as buildings are placed so a Phase 2 agent can immediately add horde units and see them reroute.

## File map

```
project.godot                          -- Engine config, input actions, autoloads
scenes/
  main.tscn                            -- Near-empty root (script does all work)
  buildings/
    town_hall.tscn                     -- Minimal stub (Phase 2 can extend)
    gatherer.tscn
    wall.tscn
    tower.tscn
  units/
    horde_unit.tscn                    -- Empty stub for Phase 2
scripts/
  main.gd                              -- Scene assembler: ground, lighting, camera,
                                          nav region, placer, HUD wiring
  camera_rig.gd                        -- RTS camera: WASD pan, Q/E rotate, wheel zoom
  buildings/
    building_data.gd                   -- Custom Resource class (class_name BuildingData)
    build_grid.gd                      -- Autoload: 64x64 occupancy map, placement validation
    building_placer.gd                 -- Ghost preview, placement, drag-walls, Delete removal
  economy/
    economy.gd                         -- Autoload: Supply counter, gatherer timers, signals
  navigation/
    nav_manager.gd                     -- Autoload: owns NavigationRegion3D ref, debounced bake
  ui/
    hud.gd                             -- Supply label, 4 build buttons, hint text
  hordes/
    horde_manager.gd                   -- Phase 2 stub with hook comments
resources/
  building_data/
    town_hall.tres                     -- 3x3, gold, free, unique
    gatherer.tres                      -- 2x2, blue, cost 4, +1 supply/2s
    wall.tres                          -- 1x1, gray, cost 1
    tower.tres                         -- 1x1, red, cost 3, height 2
PHASE1_NOTES.md                        -- This file
```

## How to run once Godot is installed

1. Install Godot 4.3 stable (https://godotengine.org/download).
2. Open the Godot Project Manager → Import → point at `C:\code\billions-clone\project.godot`.
3. Let the editor reimport (no assets need importing — all meshes are built in code).
4. Press F5 (Run Project) or click the Play button.
5. Controls:
   - WASD / Arrow keys: pan camera
   - Q / E: rotate camera
   - Mouse wheel: zoom in/out
   - 1: Gatherer | 2: Wall | 3: Tower  (Town Hall is auto-placed; key 4 is unused — see note below)
   - Left-click: place building
   - Right-click / Esc: cancel placement
   - Wall drag: hold left mouse from one cell to another while Wall is selected
   - Delete (hovering a non-unique building): remove and refund
   - N: toggle navmesh debug overlay (shows agent-walkable area flowing around buildings)

**Note on hotkey 1–4 mapping**: `_building_types` loads in array order: [town_hall, gatherer, wall, tower]. So at runtime: 1=Town Hall (already unique-placed, shows warning), 2=Gatherer, 3=Wall, 4=Tower. The HUD buttons show the same order. Consider reordering the load array in main.gd to put Town Hall last or skip it in the hotkey loop if this is confusing.

## Architecture for Phase 2

### Signals to connect
- `Economy.supply_changed(new_amount: int)` — already emitted on every change
- `BuildGrid.buildings_changed` — fires after every place/remove; NavManager already listens; Phase 2 horde rerouting should also listen here
- `BuildingPlacer.building_placed(node, data, cell)` — for any per-building Phase 2 logic
- `BuildingPlacer.building_removed(node, data)` — same

### Navmesh access
`NavManager.nav_region` is the live `NavigationRegion3D`. After a bake completes, query via `NavigationServer3D.map_get_path(nav_region.get_navigation_map(), from, to, optimize)`.

### Town Hall position
```gdscript
# At runtime (after start):
var th_node = BuildGrid._unique_placed.get("town_hall")
# or compute: center cell is (29,29) for a 3x3 footprint on 64x64 map
var th_world = BuildGrid.cell_to_world_center(Vector2i(29, 29), Vector2i(3, 3))
```

### Horde rendering
Add `MultiMeshInstance3D` as child of the main scene. The logical unit data layer lives in `horde_manager.gd`. Each frame, write transforms from unit positions into `MultiMesh.transform_array`. Building collision shapes (already `StaticBody3D` with `BoxShape3D`) are the navmesh obstacles — no extra registration needed.

### Spawn points
Phase 2 should define spawn cells at map edges. Suggested: define them in a new `resources/wave_data/` .tres (a `WaveData` resource with spawn_cells: Array[Vector2i]).

## Reviewer fixes applied after Phase 1 (read before extending)

1. **camera_rig.gd `_apply_zoom`**: was placing the camera at ground level (`Vector3(0,0,zoom)`); now positions up-and-back along the 55° pitch so it orbits the pivot.
2. **Cancel/HUD sync**: `BuildingPlacer` now emits `placement_cancelled`; `main.gd` listens and clears HUD state. Do not add duplicate Esc handling elsewhere.
3. **Removal vs. navmesh rebake ordering**: `_remove_building` now detaches the node from the tree BEFORE `BuildGrid.remove_building` emits `buildings_changed`, because `queue_free` is deferred and the rebake would otherwise still parse the removed building's collider. **Any future code that destroys buildings (e.g. horde damage) must follow the same detach-before-emit pattern.**
4. **Building load order**: Town Hall moved to last in `_building_types` so hotkeys 1–3 = Gatherer/Wall/Tower.

## API uncertainty list (check these first in a live editor)

1. **`NavigationServer3D.set_debug_enabled(bool)`** — This is the method used in `main.gd` for the N-key navmesh toggle. In Godot 4.x it may be `set_debug_navigation_enabled` or require ProjectSettings debug flags to be set first. Alternative: use `get_tree().debug_navigation` (not a real API — this was a 3.x pattern). The safest 4.3 path may be `ProjectSettings.set("debug/navigation/enable_edge_lines", true)` + `get_tree().reload_current_scene()`, or simply toggling a visible `NavigationRegion3D` mesh overlay manually. **Verify the exact method signature.**

2. **`NavigationMesh.geometry_source_geometry_mode`** and **`NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS`** — confirmed enum names in Godot 4 docs, but the exact constant name changed between 4.0 and 4.1. In 4.3 it should be `NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS` and `SOURCE_GEOMETRY_ROOT_NODE_CHILDREN`. **Verify both constant names exist in 4.3.**

3. **`Plane.intersects_ray(origin, direction)`** — returns `Variant` (null or Vector3). The null-check `if t == null` used in `building_placer.gd` and `main.gd` is correct GDScript 4 style, but the return type annotation being `Variant` means the `as Vector3` cast would panic. The code assigns to an untyped var and checks null before use — this should be fine, but double-check the exact return type in 4.3. **If it returns a bool with an out-param instead, the raycast logic needs rewriting.**

4. **`NavigationRegion3D.bake_navigation_mesh(bool)`** — the `bool` param for threaded baking was added in Godot 4.1. Should be present in 4.3. **Verify the param exists and is the thread flag.**

5. **`StandardMaterial3D.TRANSPARENCY_ALPHA` and `BaseMaterial3D.SHADING_MODE_UNSHADED`** — these enum paths are correct in 4.x but the exact prefix (`BaseMaterial3D` vs `StandardMaterial3D`) should be confirmed; in GDScript both should resolve via inheritance.

6. **Autoload order**: autoloads in `project.godot` are initialized in the order listed: Economy, BuildGrid, NavManager. `NavManager._ready()` calls `BuildGrid.buildings_changed.connect(...)` — this requires BuildGrid to already exist. The listed order guarantees this. **If Godot initializes autoloads alphabetically rather than in file order, NavManager would initialize before BuildGrid and crash.** In Godot 4, autoloads initialize in the order they appear in the `[autoload]` section — verify this behavior holds.

7. **`buildings_parent` is a child of `NavigationRegion3D`**: This is intentional so the navmesh parser finds building collision shapes as "root node children" of the nav region. If Godot's navmesh parser only walks one level of children rather than recursively, buildings added as grandchildren may not be found. **Verify the `SOURCE_GEOMETRY_ROOT_NODE_CHILDREN` mode recurses into all descendants.**
