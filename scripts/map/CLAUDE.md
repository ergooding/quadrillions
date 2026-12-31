# The map and the ground

`MapGenerator` makes a `MapData` from a `MapRecipe` and a seed. `Terrain` holds it during the run, and how buildings have shaped the ground.

## Rules

- **Layers read the ones before them.** Put a new one after those it reads, and add it to the comment on top of `MapGenerator`.
- **The same recipe and seed always give the same map.** Get chance from `_noise`, or from a `RandomNumberGenerator` with a seed made from the map's, never from the global `randf()`.
- **Ground is level or a ramp, and all else is a cliff.** Heights come only from `_make_plateaus` and `_make_ramps`, which also make sure that every plateau is connected to the middle one. What must stay off ramps asks `_kept_clear`.
- **Whatever can close a way comes before `_find_reach`.** Settlements clear their ground, so reach is worked out again after them.
- **A campaign says how many settlements a map has** (`CampaignRecipe.settlements`), and a single run leaves it to the recipe. Every recipe must have room for five.
- **Settlements lie far out** (`settlement_distance`), so that exploring takes time. Territories come after them, and both must keep clear of wherever the Town Hall can land.
- **Deposits hold amounts**, one per cell in `MapData` and added up per `Deposit`. Take from them only with `Terrain.take`, which clears a cell once it is empty. What a type of scenery holds is in its `DepositAbility`.
- **Finds** (scenery with a `FindAbility`) are listed in the recipe, loose or guarded. Give a new one a model that can be told from rocks from far away, `remains`, and the gold color for the minimap.
- **What natives do, and all that depends on where a run starts, belongs in `MapGenerator._inhabit`.** It runs again once the player has picked the landing circle, with `_start` as its middle, so those layers measure with `_from_start` and never change anything before them. A deposit may then close the middle of the map, so nothing after it may take for granted that one can walk from there. The land itself uses `_from_middle`.
- **The Town Hall is at `MapData.home`, not in the middle of the map.** The player only lands after the map is made. Whatever depends on where the Town Hall is belongs in `MapGenerator.move_home`.
- **Settings go in `MapRecipe`**, with a comment that says what a higher number does.
- **What a kind of ground does is in its `TerrainType`**, such as `drag`, `slide` and `is_closed`. Rules ask for those, not for the kind.
- **What stands on the ground is not a kind of ground.** Rocks, trees and the dense kinds of both are types of scenery (`SceneryData`) made of [parts](../abilities/CLAUDE.md), at most one per cell. A new type is a file in `resources/scenery/`, a constant in `MapGenerator` and a place in its list of ids, in the same order. Its look is a list of `SceneryPart`, and `variants` of which each piece gets one.
- **Ask `MapData` about a cell**, not its arrays: `is_closed` (ground or scenery), `resource_at`, `material_at`.
- **Everything names a material** (`Substance`). Rules ask for its properties, not for which one it is.
- A new kind of ground is a file in `resources/terrain/`, a constant in `MapGenerator` and a place in its list of ids, in the same order. The generator decides where it goes.
- After changing the generator **or a recipe**, look at many seeds of every recipe in `resources/map_data/`: most first tries should pass the checks at the end of `MapRecipe`, enemies reach the Town Hall from every settlement, also after `settle_around` near the corners, there are deposits near the start and many places to land, and nobody gets stuck.

## Must stay in sync

- `Terrain._height_in` and `ground_heights.gdshaderinc` are the same formula. Change both.
- `MapData.depth_at` and the `shore` texture of the ground both come from `MapData.distances`. While planning, `ground.gdshader` draws a blue line around water, and darkens it, where it is deeper than `Travel.wades` of the giant. Everybody who wades must have the same limit, or that is wrong for somebody.
- `Terrain.water_level` and `bank` in `ground.gdshader` are the same curve, once by depth and once by the distance to the shore, which is half a cell less.
- `DETAIL` in `ground_field.gd` and `DETAIL` in `ground.gdshader` are the same number.
- **The terrain only changes through `Terrain.clear`.** Whatever keeps a copy must listen to `Terrain.cleared` for what stands there (`Economy`, the ground's textures, `SceneryField`, the minimap), or `Terrain.opened` for where one can walk (the navmesh, `FlowGround`).
- The shape of the ground always follows from the natural heights and the buildings that stand, not from the order they were built in. A building never shapes ground beyond a cliff or a lake (`_spread_of`).

## Drawing on the ground

- Markers stay at `y = 0` and use `Terrain.marker_material`, which lays them on the ground.
- Use `Terrain.pick` to find the ground under the cursor.
- There are thousands of trees and rocks. Keep their meshes simple. `SceneryField` draws them with a `MultiMesh` per part and chunk of the map.
- **What gets removed leaves something behind**: the `remains` of a `SceneryData`, a type of its own that is only a look. Every type that holds a deposit needs one. `SceneryField` draws it where the thing was.
- **Clutter** (grass, reeds, pebbles, crags) is only a look, and is set in the `TerrainType`, as are `puddles` and `stones`. It must not look like something to collect.
- **The ground is made of hard pixels.** In `ground.gdshader`, work with `fine`, not `cell`, and use `step` or `stepped` instead of `smoothstep` between colors. Only what `paint` takes from `ground.png` goes by `cell`, because that texture has hard pixels of its own, twice as fine.
- **The look may round things off, but planning must show the true cells.** The ragged shores in `ground.gdshader` become cells while `planning` is 1. Water keeps its natural look then, and `water_lines` draws the true edges over it. Do one or the other with whatever you add.
