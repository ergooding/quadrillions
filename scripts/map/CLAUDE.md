# The map and the ground

`MapGenerator` makes a `MapData` from a `MapRecipe` and a seed. `Terrain` holds it during the run, and how buildings have shaped the ground.

## Rules

- **Layers read the ones before them.** Put a new one after those it reads, and add it to the comment on top of `MapGenerator`.
- **The same recipe and seed always give the same map.** Get chance from `_noise`, or from a `RandomNumberGenerator` with a seed made from the map's, never from the global `randf()`.
- **Settings go in `MapRecipe`**, with a comment that says what a higher number does.
- **What a kind of ground does is in its `TerrainType`**, such as `drag`, `slide` and `is_closed`. Rules ask for those, not for the kind.
- A new kind of ground is a file in `resources/terrain/`, a constant in `MapGenerator` and a place in its list of ids, in the same order. The generator decides where it goes.
- After changing the generator, look at many seeds: enemies reach the Town Hall from every settlement, there are deposits near the start, and nobody gets stuck.

## Must stay in sync

- `Terrain._height_in` and `ground_heights.gdshaderinc` are the same formula. Change both.
- `GROUND_DETAIL` in `main.gd` and `DETAIL` in `ground.gdshader` are the same number.
- **The terrain only changes through `Terrain.clear`.** Whatever keeps a copy of it must listen to `Terrain.cleared`: the navmesh, `FlowGround`, the ground's textures, the trees and the minimap.
- The shape of the ground always follows from the natural heights and the buildings that stand, not from the order they were built in.

## Drawing on the ground

- Markers stay at `y = 0` and use `Terrain.marker_material`, which lays them on the ground.
- Use `Terrain.pick` to find the ground under the cursor.
- There are thousands of trees and rocks. Keep their meshes simple, and draw them with a `MultiMesh`.
