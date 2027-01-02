# Buildings

A building is a data file made of parts. Read [the building blocks](../abilities/CLAUDE.md) first.

## Adding a type of building

1. Copy a file in `resources/building_data/`, and add a row to `resources/combat/buildings.csv` for its combat numbers. So does every next level. See [the data file rules](../../resources/CLAUDE.md).
2. Add its `id` to `BUILDINGS` in `main.gd`. That order is the order in the build menu.
3. Set `category`, which is its page in the build menu. A page has room for nine, the ninth in the slot of the demolish button. The Defensive page has room for five, because the shapes for drawing walls take four slots; its fifth is in the slot of the demolish button.
4. Draw an icon for its `id` in `IconArt.PICTURES`.
5. Without a `model`, it gets a stand-in in its `color` with its icon on the roof. To make a model, see [art](../../art/CLAUDE.md).
6. If it must be researched first, set `needs_tech`. `needs_level` asks for a level of the Town Hall, `needs_building` for another building, and `is_only_one` allows one of all buildings that have it.

**A next level** is a file of its own with the same `id` and `footprint`, listed in `upgrades` of the level before. If there are several, the player picks one. Its `cost` is the price of the upgrade. `icon` names a picture of its own if the level is a different kind, such as the Citadel.

**An improvement** is a file in `resources/improvement_data/`, listed in `improvements` of every type that can have it. Use it for a single number that gets better while the building stays what it is, and a next level when it becomes something else. Every step for a tower names in `needs_tech` what has to be researched for it. Each step names its whole effect, not what it adds to the step before. `needs_level` of a step asks for a level of the Town Hall. With `first_level = 1`, a building without any step shows as level 1. For the attack of a building that is there, ask `Improvements.attack_of`.

Those that share a `slot`, such as the elements of a tower, take each other's place and get a page of buttons. How many different elements a base can use depends on the Town Hall: ask `Improvements.room_problem` before putting one in.

**What can go on top of a building**, such as a tower on a wall, is listed in its `can_carry`. It must have the same footprint. It keeps the share of its health when it goes up or comes off, because towers are weaker than walls.

**Actions** follow from the parts of a building, in `BuildingActions.of`. `CommandData` is for what isn't training, upgrading and so on, such as repairing.

**Natives go for every building** unless its `target_distance` is negative, as for walls.

If a type needs behavior that no part has, add a part. The id checks for the wall and the Town Hall are old; don't add more.

## The life of a building

A system that acts on buildings listens to `BuildGrid` and keeps its own state per node:

| Signal | When |
|---|---|
| `site_changed` | A site is going to be another building, such as a tower instead of a wall. |
| `site_added`, `site_removed` | It was placed but isn't built yet, or no longer is a site. A site blocks nobody and does nothing. |
| `building_registered` | It is finished and stands. Start here. |
| `building_upgraded` | It got the data of its next level. Read anything you kept from the old data again. |
| `building_improved` | One of its improvements went up. |
| `building_lifted`, `building_settled` | It walks and is off the grid, then stands again. |
| `buildings_lowered` | Walls went down and are open to everybody, or came up again. They stay registered. |
| `building_unregistered` | It is gone, for whatever reason. Clean up here. |
| `building_destroyed` | Enemies destroyed it. Not sent when the player demolishes it. |

## How it looks

- `BuildingLook` is the child "Look" of every building: its model, what moves, and how it goes up. It decides nothing. `BuildingLooks` tells it what the systems do: training, research, batches that come in, launches and shots. One with the movement `run` works for as long as it stands. A building without a movement for it just stands there.
- **Every building goes up in the same way**: a lattice shows what is planned, and the building fills it from the ground up inside a `Scaffold`. An upgrade does the same with the next level. This works for any model, so don't make one for a single type. If the next level has the movement `grow`, it shows how far the upgrade is: that is how the roots of the Town Hall spread.
- Every building stands on a dark slab that shows its cells, unless `has_slab` in its data file is off, as for the Town Hall, which roots in the bare ground.
- **Walls must link**, to all eight neighbors and also as sites. A model links if it has the parts `post`, `arm`, `diagonal` and `straight`. What a wall can carry gets the wall's arms (`BuildingLook.join_wall`). Where two buildings touch only at a corner and don't both have an arm (`BuildingLooks.are_joined`), `CornerJoints` puts a post, never higher than a wall.

## Rules

- **What you see is what you build.** `BuildingPlacer.plan` lists what the next click places. The preview draws it and placing builds it, so a new placement rule goes there and in neither of the two.
- **A building can face four ways**, its `facing` (`BuildingData.AHEAD`). `footprint` in the data file is for the first of them, so for cells ask `BuildGrid.size_of` or `footprint_of` for a building, `PlannedBuilding.footprint` for a planned one, and otherwise `BuildingData.turned`. Only the model in a `BuildingLook` is turned, the rest of it has the directions of the world. `FrontMark` is the arrow at the front.
- What walks must be as wide as it is deep, because it takes on the direction it went.
- **Building is only possible in the `BuildArea`**, around buildings with a `TerritoryAbility`. Every level of such a building needs the part, or the area shrinks with the upgrade.
- **Walls are drawn in shapes** (`is_drawn` in the data file). A shape is a function in `WallShapes` that returns its cells in order, a `BuildingPlacer.Tool`, and a line in `HUD.WALL_TOOLS`. Each cell must touch the next.
- Gaps of one cell are open to enemies and units, and buildings that touch only at a corner are closed.
- `BuildGrid` is the only record of which cells are taken, and of the stands of units that close the way. `is_free` is true on lowered walls, where one can walk but not build; for what closes the way, ask `closed_cells` or `closing_footprints`. It doesn't count stands: a building may go there, and the unit moves aside.
- **Ask `BuildGrid.full_health_of` for the health of a building**, not its data: what it touches can change it (`Masonry`).
- **Undo must keep working.** If a building gets new state that should survive demolishing and undoing, add it to `BuildHistory.Entry`, as the improvements are.
- **Commands act on the whole selection.** Go through `Selection.buildings`, or `leading_buildings()` for what only fits one type, not just `building`.
- **Repairs need a worker** beside the building. `Repairs` keeps what is ordered and what it costs, and `Construction` sends the workers.
- **Give a new type a `SightAbility`**, or it stands in the fog.
- Demolishing gives back all that was paid, including upgrades and the queue.
