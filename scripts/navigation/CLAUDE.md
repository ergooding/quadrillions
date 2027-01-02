# Finding the way

Enemies and the player's units find their way differently, but obey the same walls and gaps, and the same cliffs unless a `Travel` says otherwise:

- **Enemies** follow a `FlowField`, one per type, like water down a drain.
- **The player's units on foot** use a navmesh that `NavManager` bakes from the grid. It has the shallow water too. The one without it is for locals who left the flow, and for finding a way around the water.
- **Units on wheels, on legs and giants** use a `WayGrid`, A* on the grid for one kind of `Travel`.
- **Elevators** join the levels for all of the player's units. `NavManager.find_path` leads over them by itself when that is shorter.
- Walking buildings use A* on the grid too, because they are wider.

## Rules

- **All enemy movement belongs in `FlowCore::step`** ([C++](../../native/CLAUDE.md)). The route preview runs it too, and planning depends on the preview being exact. So `step` may only use the ground, the layout and the body itself. It must not use chance, the current time or other enemies. Crowds count only by the size of the wave, which the field is made with.
- The one exception is being thrown by an explosion (`Flight`), which the preview can't know about. It obeys the same walls, stands and cliffs, and afterwards `step` goes on from there.
- **The only enemies that don't flow** are those who live in a territory or guard a settlement. `Territories` moves them, also when they chase the player out of it.
- **A few natives of a wave leave the flow** to attack units near it; see `Holding`. They go back to it afterwards.
- **Natives ask `NavManager.find_path_on_foot`**, as they can't use elevators and would wait at one forever.
- **Ask `NavManager.find_path(from, to, travel)`** for a way of the player's units, never the navmesh or a grid. Whatever counts how far units walk must count elevators as well, as `Gathering` does.
- **What a `Travel` crosses of closed ground has a limit**, `climbs` for cliffs and `wades` for water. `Travel.together` takes the lowest of a group, so nobody is led where only others can go. A new kind of closed ground needs the same. All who wade have the same limit, that of `foot.tres`.
- **Water is only for passing through.** `BuildGrid.is_free` says where somebody can stay, which is never in water, and `NavManager.is_open_to` where a unit can be for a moment. Whatever moves a unit on foot asks the second, and whatever gives it a place the first.
- **A search for a way that isn't there goes over the whole map.** `OpenAreas` knows which ground hangs together, so `find_path` goes to the nearest spot one can get to instead. Whatever asks again and again whether somebody can get somewhere, such as workers looking for a site, asks `NavManager.may_reach` first.
- **Nobody may get stuck.** Heights always lead down to the Town Hall, or through the weakest building if there is no way. A sideways push must stay weaker than the way down (`MAX_SLIDE`), and `steady` frees a body that is held against a wall. A step only looks at the cells beside where it starts, so it must stay shorter than a cell: with thousands of natives some wait long for their turn (`LONGEST_STEP`). Whoever still gets into closed ground goes to the nearest open cell (`step_out`). After changing any of this, test many seeds and random mazes.
- **The numbers of the movement are in `flow_field.gd`**, which hands them to `FlowCore`. Changing one needs no compiler.
- The same map, seed, enemy type and buildings must always give the same streams.
- **Standing units close cells too**, through the stands of `BuildGrid`. Whatever makes a `FlowLayout` must pass them, and the preview the planned ones.
- **Large locals need wider gaps** (`needs_gap` in `sizes.csv`). Only what can be broken may make a way too narrow for somebody, never the terrain, or they would be stuck. The building that they break must be one that they can reach from where they stop. A type that needs three cells can still dither among scattered single rocks and walls: solve that before adding one.
- **Lowered walls close nothing.** Whatever makes a `FlowLayout` for a plan must pass those that will be lowered, as `RoutePreview` does.
- **Fields are made in the background.** Never change a `FlowGround` or `FlowLayout` that is in use. Make a changed copy, as `with_changed` does.
- Many fields can be needed at once, one per type. Start their tasks with high priority, as the navmesh is baked in the same pool.
- When the terrain opens (`Terrain.opened`), the navmesh, the `WayGrid`s and `FlowGround` must all follow.
- `NavManager.navmesh_updated` says that new paths can be found. `BuildGrid.buildings_changed` comes too early for that.

How it works is in "Navigation" in [TECH.md](../../TECH.md).
