# Tech Stack & Architecture

## Engine decision: Godot 4.x

Rationale:
- Scenes/resources are plain text (`.tscn`/`.tres`) — editable and diffable as files directly, not locked behind a GUI or binary format. That matters a lot for an AI-assisted workflow.
- Built-in `NavigationServer3D` + `NavigationAgent3D` + `NavigationObstacle3D` map directly onto "buildings reshape pathing" without hand-rolled pathfinding.
- `MultiMeshInstance3D` + GPU-driven rendering handles large uniform unit counts (hordes) cheaply.
- Free, open source — no per-seat licensing risk if this ever goes commercial.
- **Ceiling note**: if scale eventually needs to go past what GDScript/C# + built-in navigation comfortably handles (many thousands of concurrently-pathing agents), revisit. Options at that point: C# for hot paths, custom batched steering, or migrating only the perf-critical systems. Don't reach for that preemptively.

## Scripting language split
- **GDScript**: game logic, UI, building placement, wave/economy systems. Fast iteration, easiest to read/write/refactor as plain text.
- **C#**: only if profiling shows a specific hot path (e.g. per-agent steering at high unit counts) actually needs it. Not a default.

## Vertical-slice architecture

### Navigation / pathing (the core mechanic)
- Single `NavigationRegion3D` covering the map.
- Buildings, once placed, register as navmesh-carving obstacles (bake source geometry from building collision shapes) so the navmesh updates as the player builds/removes things.
- The navmesh is for the player's units only. Enemies use flow fields (`scripts/navigation/flow_*.gd`):
  - `FlowGround`: terrain plus the run's seed, for one enemy type. Made once per run.
  - `FlowLayout`: which cells buildings stand on, or would stand on, and how hard they are to break through.
  - `FlowField`: the heights for a ground and a layout, and `step`, which moves a `FlowBody`. `HordeManager` keeps one per enemy type and makes it again when buildings change (about 5 ms on Evan's PC). `RoutePreview` makes its own in the background.
- Heights spread from the Town Hall like a wave front (eikonal equation), so directions are smooth rather than limited to the grid's eight.
- Anything that changes how enemies move belongs in `FlowField.step`, or the preview stops being true.
- To repeat a run's streams, set `HordeManager.run_seed`.

### Horde rendering/perf
- Horde units are data (position, health, state) driving `MultiMeshInstance3D` transforms — not one scene-tree node per unit — to keep hundreds/thousands of units cheap.
- Combat/AI logic operates on the data layer; only a lightweight logical object exists per unit, no heavy per-unit scene nodes.

### Building placement
- Grid-snapped placement — simplest to reason about, fastest "is this navmesh-legal" checks.
- Placement validation: decide once the slice is playable whether to reject placements that fully seal the map, or allow "sealing yourself in" as a valid (bad) player choice.

### Abilities
- `BuildingData` and `UnitData` both extend `EntityData`, which has a list of `Ability` resources (`scripts/abilities/`). An ability holds only settings, shared by everything of the type.
- Systems do the work for whatever has the ability: `TowerSystem` (buildings that attack), `WalkingBuildings` (buildings that move), `UnitManager` (units), `Economy` (income, extraction, supplies), `Construction` (workers) and `Training`. State during play is kept there, in `Weapon` and `Mover` objects for attacking and moving.
- To ask a type for an ability, use `AttackAbility.of(data)`, which gives null if it has none. Don't check a type's id.
- A walking building is lifted off `BuildGrid` and settled again on arrival (`building_lifted`, `building_settled`). In between it keeps its health and stays registered. Walking buildings find their way with A* on the grid, because the navmesh only fits things as small as a zombie.
- `BuildHistory` keeps the undo and redo steps. It puts a building back as a site with its work already done, so it returns through the same signals as any finished building.
- A placed building is first a site on `BuildGrid` (`site_added`, `site_removed`), and `Construction` sends workers to it. `building_registered` only fires once it is finished, so systems never see unfinished buildings. Its node stays the same, but is on no collision layer until then, so the navmesh ignores it.
- `Upgrades` swaps a building's data for that of its next level (`building_upgraded`). A system that keeps something from the data must listen to that.
- Enemies still have their own `EnemyData` with fixed stats.

### Project structure (starting point)
```
billions-clone/
  project.godot
  scenes/
    main.tscn              # map + camera + UI root
    buildings/
      town_hall.tscn
      wall.tscn
      tower.tscn
    units/
      horde_unit.tscn       # logical unit, multimesh-driven visual
  scripts/
    abilities/              # what buildings and units can do
    economy/
    navigation/
    hordes/
    buildings/
    ui/
  resources/
    building_data/          # .tres resource files: cost, footprint, abilities
    enemy_data/             # stats and loot
    map_data/               # starting resources, deposits, terrain and spawns
    terrain/                # kinds of ground
    wave_data/
```

## Assets
- No modeling/import pipeline needed for M0 — everything is Godot primitive meshes (`BoxMesh`, `CapsuleMesh`, `CylinderMesh`) with flat `StandardMaterial3D` colors.
- Deferred: import pipeline, animation, VFX, audio — until the mechanic is proven fun.
