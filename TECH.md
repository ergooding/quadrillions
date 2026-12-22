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
- Horde units use `NavigationAgent3D` for path queries + local avoidance (RVO) — no custom steering code needed for M0.
- Town Hall position is the fixed navigation target for all horde units.

### Horde rendering/perf
- Horde units are data (position, health, state) driving `MultiMeshInstance3D` transforms — not one scene-tree node per unit — to keep hundreds/thousands of units cheap.
- Combat/AI logic operates on the data layer; only a lightweight logical object exists per unit, no heavy per-unit scene nodes.

### Building placement
- Grid-snapped placement — simplest to reason about, fastest "is this navmesh-legal" checks.
- Placement validation: decide once the slice is playable whether to reject placements that fully seal the map, or allow "sealing yourself in" as a valid (bad) player choice.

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
    economy/
    navigation/
    hordes/
    buildings/
    ui/
  resources/
    building_data/          # .tres resource files: cost, footprint, stats
    enemy_data/             # stats and loot
    map_data/               # starting resources and deposits
    wave_data/
```

## Assets
- No modeling/import pipeline needed for M0 — everything is Godot primitive meshes (`BoxMesh`, `CapsuleMesh`, `CylinderMesh`) with flat `StandardMaterial3D` colors.
- Deferred: import pipeline, animation, VFX, audio — until the mechanic is proven fun.
