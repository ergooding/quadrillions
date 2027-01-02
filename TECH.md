# Tech Stack & Architecture

## Engine decision: Godot 4.x

Rationale:
- Scenes/resources are plain text (`.tscn`/`.tres`) — editable and diffable as files directly, not locked behind a GUI or binary format. That matters a lot for an AI-assisted workflow.
- The built-in `NavigationServer3D` finds ways for the player's units on foot. Enemies, and units with other ways to move, needed pathfinding of our own; see "Navigation" below.
- `MultiMeshInstance3D` + GPU-driven rendering handles large uniform unit counts (hordes) cheaply.
- Free, open source — no per-seat licensing risk if this ever goes commercial.
- **What it can't do**: GDScript is too slow to move thousands of enemies one by one, and its threads wait for each other. That work is in C++.

## Scripting language split
- **GDScript**: everything that decides something, and the interface. Fast iteration, easiest to read, write and refactor as plain text.
- **C++**, as a GDExtension in [native](native/CLAUDE.md): only what has to be done for thousands of enemies or for every cell of the map. The libraries for Windows and Linux are in the repository, so nobody needs a compiler to play. It replaces the C# that was planned for this.

## Architecture

### Navigation / pathing (the core mechanic)
- The navmesh is for the player's units on foot only. `NavManager` makes it straight from the grid: the map's open ground, with the buildings cut out. It is flat and doesn't read the scene, so buildings have no collision shapes. Baking takes about 0.1 to 0.2 seconds in the background.
- `OpenAreas` is made with every navmesh and used as long as that is (about 2 ms on a slow cloud machine). It says which open cells hang together. Without it, finding out that there is no way took 15 ms per search, against 0.3 ms for finding one: 15 workers with 8 sites they couldn't get to stopped the game for up to 1 s, every 2 s. Now it is 3 ms. A `WayGrid` doesn't have this yet.
- `Travel` (`resources/travel/`) says what ground a unit crosses, how fast, and how wide it is. For all but those on foot, `NavManager` makes a `WayGrid` the first time it is asked (100 to 170 ms on a slow cloud machine), and keeps it up to date. A way takes 5 to 15 ms across the map. Units look for one only every quarter of a second at most.
- **Units on foot wade**, and locals don't, though both walk on a navmesh. So on maps with shallow water `NavManager` bakes a second one that has it, with `OpenAreas` of its own, beside the first. `find_path` takes the way over it. If that leads through water, it also looks for one over the first and takes the quicker, which makes a search about 1.5 times as long on average. The two are taken up in different frames, because that is the longest part of a bake for the main thread (30 to 50 ms each on a slow cloud machine).
- An elevator that works is a `Lift` in `NavManager.lifts`. `find_path` compares the direct way with ways over them and puts the ends of a ride into the path. `Elevators` moves whoever has a `ride`.
- Enemies use flow fields (`scripts/navigation/flow_*.gd`):
  - `FlowGround`: terrain plus the run's seed, for one enemy type. Made once per run.
  - `FlowLayout`: which cells buildings stand on, or would stand on, how hard they are to break through, and the height of the ground. `tight` marks the cells near something closed; everywhere else a step can skip looking at the neighbors.
  - `FlowField`: the heights for a ground and a layout, and the movement along them. `HordeManager` keeps one per enemy type and makes it again in the background when buildings change (about 6 ms on a slow cloud machine, and as much again for the ways through buildings, which are only made once somebody is shut in). Until it is ready, enemies follow the old field but don't walk through new walls. `RoutePreview` makes its own.
- **Units that close the way** take a "stand" on `BuildGrid` (`take_stand`, `leave_stand`, `stands_changed`): a list of cells, from one end of the line to the other, that `FlowLayout` closes like a building with the unit's health. `is_free` ignores stands, so the player's own units and buildings aren't blocked by them, and the navmesh doesn't change. `StandPlanner` picks the cells of a line and `DigInPlanner` those of a ring. A unit with a `camp` digs in, and its cells are also `FlowLayout.targets`. `UnitManager.trial` is a ring that is only shown. `RoutePreview` uses `UnitManager.planned_stands`, which is where units will be once they have arrived.
- **Lowered walls** (`Lowering`, `BuildGrid.set_lowered`) keep their cells but close nothing: `is_free` is true on them, and `closing_footprints` and `closed_cells`, from which the navmesh, `WayGrid` and `FlowLayout` are made, leave them out. The signal is `buildings_lowered`. `RoutePreview` takes `Lowering.planned_lowered()`, which counts orders that are still under way. When a way opens, `HordeManager` waits for the new fields and then has those who were breaking through a wall look again.
- Buildings that natives go for (`FlowLayout.targets`) are drains too, which start higher than the Town Hall by their `target_distance`. So finite heights don't mean that there is an open way to the Town Hall.
- Heights spread from the Town Hall like a wave front (eikonal equation), so directions are smooth rather than limited to the grid's eight.
- **Room**: a type with a `needs_gap` above 1 (`sizes.csv`, `FlowGround.needs_gap`) has cells that are `narrow`, because no free square of that width covers them. They are closed in the open heights. In those through buildings they cost as much as clearing the cheapest square there, and `clears` names the building to break for it. Two neighbors that each have a square but share none are both closed, and so is a cell whose free squares don't hang together, as between two walls that stand diagonally. `likes_gap` only adds `SQUEEZE` to narrow cells. Rocks, trees and water lower the width that is asked for at a spot.
- **Spillover**: a field is made with the crowds of the wave (`WaveSpawner.crowds_of`), counted by the room each native takes up (`EnemyData.room_taken`). It finds narrow gaps, works out how long the last of a crowd would wait there, and gives a share of the bodies (`FlowBody.spill`) a second set of heights in which the gap costs that much. No body looks at any other.
- **The work is done in C++**: `FlowCore` makes the heights and moves everybody of a type at once (`move`), and `RoutePreview` goes the same steps with `follow`. `FlowField` hands it the numbers, which are only there. How to build it is in [native](native/CLAUDE.md).
- Anything that changes how enemies move belongs in `FlowCore::step`, or the preview stops being true.
- To repeat a run's map and streams, set `Terrain.next_seed` before the scene loads. For scripted runs that must go exactly the same, also turn off `HordeManager.flows_in_background`.

### Runs and debug mode
- `GameRun` starts runs and goes to the menu. It resets the autoloads in between, so always change scenes through it. `scenes/main_menu.tscn` opens first; to skip the menu, run `scenes/main.tscn`.
- `GameRun.setup` is a `RunSetup`: world type, mission, seed, danger, cargo and what the faction adds. `main.gd` reads it, and a run started without one is a skirmish whose Town Hall stands in the middle of the map at once. With `picks_landing`, which `GameRun.begin` sets, `main.gd` makes the land, the camera, the weather and mist over everything, and waits for the `CircleScreen`. `Terrain.settle_around` then has `MapGenerator` do its later layers again (`_inhabit`: starting deposits, settlements, territories, finds), away from the circle. Only after that are the ground and the scenery made, because they show what lies there, and the mist draws back from the circle. Next `main.gd` waits for the `LandingScreen`. `LandingZone` has the rules for both. `Terrain.land_at` stores the cell as `MapData.home` and works out again what depends on it: what can be reached, and the order of the settlements. Everything else is made after that, so it may rely on `home`. After an expedition `GameRun` tells `Campaign.current` how it ended.
- `DebugMode` (`scripts/debug/`) is only added when `GameRun.is_debug` is set. It adds enemies with `HordeManager.spawn`, as the waves do, and tells `RoutePreview` where they come from.
- For instant building, `DebugMode` calls `finish_all` every frame on its `makers`: `Construction`, `Upgrades`, `Improvements`, `Training` and `Research`. A new system that makes or upgrades buildings or units over time needs a `finish_all` too, and a place in that list in `main.gd`.
- `DebugMode.set_doctrines` changes what the faction has while a run goes on, with `Progress.bring_assets`, and keeps it in `GameRun.setup`, which is saved with the run. `Progress.assets_changed` says so. A system that keeps a part of something that stands, such as the attack of a tower, must take it anew then, or it goes on with the old one.
- For free and unlocked play, `DebugMode` sets `Economy.is_free` and `Progress.is_open`, which only it may do. So ask `Economy` (`can_afford`, `missing`, `can_support`) and `Progress` (`problem`, `level_problem`, `tech_problem`) whether the player can have something, rather than comparing amounts or levels.

### Saved games
- `main.gd` asks every system for a dictionary of plain values (`_describe_run`) and hands it back to them in a new scene (`_restore_run`). `SaveLinks` numbers buildings, units and natives, so that they can name each other, and names data files by their path. `SavedGames` writes it: a head that can be read alone, and then the run, packed and with a checksum. A file is written beside the old one before it takes its place. They are in `user://saves`.
- `GameRun.resume` reads a file, sets up the run and its campaign, and starts `main.tscn` with `GameRun.saved`.
- The whole map is saved, not only its seed, so later changes to the map generator don't matter to a saved game.
- Paths, flow fields and the navmesh aren't saved. They are worked out again, so how natives and units find their way can change without breaking saved games.
- Measured in the cloud: a base of 27 buildings with 200 natives takes 20 ms and 160 KB, and 2000 natives 105 ms and 340 KB. Loading takes as long as starting a run. [Rules](scripts/saves/CLAUDE.md).

### Map and height
- `MapGenerator` makes a `MapData` from a `MapRecipe` and a seed (about 0.1 s). A map that fails its checks is made again. A new layer goes after the ones it reads.
- `Terrain` (autoload) holds the map of the run, and how buildings shape the ground. Heights belong to the corners of cells.
- **Positions are flat**: everything is worked out with `y = 0`, and height is added when drawing, with `Terrain.lift` or `height_at`. Buildings stay at `y = 0` too, and only their `Look` child is raised. Markers use `Terrain.marker_material`, whose shader lifts them onto the ground. To find the ground under the cursor, use `Terrain.pick`.
- The ground is drawn finer than the cells: `ground.gdshader` picks colors per sixteenth of a cell, and the mesh has four points per cell where it isn't level (`GroundField`). Level cells away from water are two triangles. The curves between corners are worked out twice, in `Terrain._height_in` and `ground_heights.gdshaderinc`, which must stay the same.
- Lakes are drawn by the ground's shader too. `main.gd` gives it a texture with the distance to the nearest shore, whose zero line is the coast. Lakes lie a little lower than `Terrain` says, which is only a look. Waves, foam and rings of rain use the weather's wind, rain and clock, so they stand still while the game is paused. Units in water are drawn from its surface (`Terrain.water_level`), and `Wading` draws the rings and drops around them. `UnitManager` tells it about everybody it draws in water.
- What is scattered over the map (`SceneryData`: rocks, trees, the dense kinds of both) is stored in `MapData.scenery` as one number per cell, not as objects. `SceneryField` draws it in chunks of 32 cells, so that what is off screen costs nothing. Ask `MapData` what is on a cell: `is_closed`, `resource_at`, `material_at`.
- `Terrain.clear` takes away what stands on a cell, the only thing that changes the map during a run. Whatever keeps its own copy must listen: to `Terrain.cleared` for what stands there (deposits, drawing, minimap), and to `Terrain.opened` for where one can walk (the navmesh and `FlowGround`). `opened` only comes if the cell was closed, and `BuildGrid.buildings_changed` follows right after. `FlowGround` is replaced by a changed copy, because fields are made from it in the background.
- The current shape always follows from the natural heights and the buildings that stand (`Terrain.heights_with` for a planned layout), so the preview can be exact. Because of that, it can be worked out from any earlier shape by doing only what differs again, each corner once (`_heights_for`).

### Finds
- What units can take is a type of scenery with a `FindAbility`. `MapGenerator._make_finds` places them, `Finds` watches who is beside them, and `Terrain.clear` takes them away, which also shows what they leave behind. `DepositLabels` draws their texts.

### Weather
- `WeatherMaps` works out clouds, rain and wind on 72 by 72 tiles of 4 cells, from a `WeatherRecipe`, the map and its seed. Each step moves clouds and rain by looking up what was upwind (semi-Lagrangian advection), then lets the terrain and the fronts change them.
- `Weather` makes a step every half second of game time in the background (about 5 ms), and shaders blend between the last two.
- A shader that should react to weather includes `weather.gdshaderinc`, and its material goes through `Weather.follow`. For plants, use `Weather.plant_material`.
- Cloud shade is one see-through sheet over the whole window (`cloud_shade.gdshader`) that finds each pixel's place on the map from the depth. So buildings and units need no special material, and see-through things, which are drawn later, are not dimmed.
- The clouds seen from above are one box over the map (`clouds.gdshader`), whose shader follows each line of sight through the layer in 28 steps. It uses the same shape as the shade, so the two always match. It fades in by the height of the camera (`Weather.CLOUDS_FROM`) and costs nothing below that. Rain never starts above `WeatherRecipe.cloud_height`.
- For rules that depend on weather, such as `Fire`, `WeatherMaps.at` gives the numbers at a spot. The steps run in another thread, so read them only between two steps, as `Weather._finish_step` does, or when `Weather.stepped` is sent.
- The sky (`sky.gdshader`) is a sheet behind everything, which finds where each line of sight meets the layer of clouds and asks for the same shape there.

### Fog of war
- Where unexplored land would show, `mist.gdshader` paints what one sees where there is no land at all: `sky_at` in `sky.gdshaderinc`, which the sky uses too. So there is no seam or step between unexplored land and what lies beyond the map, only a slightly darker mist from the border on (`mist_at`), and no outline of the land. Over explored land close to that, it blends into the same. For that `MistEdge` works out how many cells it is from each to the nearest unexplored one, about 20 ms on a worker thread whenever more was explored, and the shader blends from the last such picture to the next. Up to `HIDDEN` cells nothing shows; an unexplored cell never has more than 0.86 anywhere in it. Cells look narrow far away and from low down, so far land also gets a soft edge on the screen, from 16 samples around the pixel. The direction of a pixel must not come from its depth, or rounding shows a trace of the land. The outline of a model lies on the sky beside it, so a pixel of sky there takes on the veil of the model.
- `Vision` (`scripts/vision/`) goes over everything with a `SightAbility` about seven times a second and keeps one pixel per cell: unexplored, explored or in sight. `FogLook` draws that over the whole window like the shade of clouds, in two sheets: `fog.gdshader` darkens what is out of sight, and `mist.gdshader` covers what is unexplored. The minimap uses the same texture. During the landing there is no `Vision` yet, so `FogLook` gets a texture of its own from `LandingZone.seen_from_orbit`.
- `HordeUnit.is_seen` says whether a native shows. The simulation doesn't use it.
- `Vision.settlement_found` tells `WaveSpawner` about every settlement that is met (`make_contact`). It keeps the time until all others know (`warning_left`, from `GameMode.warning_time`) and leaves those that don't out of `senders_of`, which the preview uses too. When a main hall falls, `_on_settlement_beaten` checks whether the first wave comes later (`GameMode.delay_if_beaten`) and whether all others know now. `RoutePreview` leaves out streams from settlements that aren't revealed.

### Civilizations
- How each fights is made of parts that any type can have: `ShieldAbility`, `ChargeAbility`, and `builds_up` and `prefers_buildings` in `AttackAbility`. `Civilization.numbers` scales its waves, and `tactics` and `answer` are the texts about it.
- A charge is counted in `FlowBody.run` by `FlowCore::step`, from the way and distance only, so the route preview charges too.
- `HordeManager.shoot` is how natives and their buildings shoot. Shells of natives are `Shots.launch_at`, and land in `HordeManager.hit_player`.
- A `Civilization` lists who fills each `Role`, its buildings and what stands in its square. Wave schedules (`WaveOption.role`) and groups (`GroupMember.role`) only name roles, and `WavePlan` and `Territories` look up who that is. So every world type works with every civilization.
- `MapData.civilization` is the one of the run. It comes from `RunSetup.civilization`, which `Campaign` sets for each world, or from the seed of the map (`Civilization.of_seed`). Which one it is changes nothing else about the map.

### Native buildings and territories
- A `Settlement` has a list of `NativeBuilding`s, which `HordeManager` keeps among its units, so that towers and units hit them like natives. `NativeBuildings` does what their parts say, and `SettlementField` draws them.
- `Territories` moves the natives with a `territory` instead of the flow. `HordeUnit.chase_left` says how long one goes on after the player. They count towards the 5000, but not as raiders (`HordeManager.raider_count`).
- 1,900 natives with fog on took 20 to 23 ms at worst per physics step on the slow cloud machine once they had set out, and up to about 90 ms in the first moments.

### Natives that leave the way for a unit
- `Holding` sends natives of a wave to units with a free place (`PlayerUnit.draws`), on the navmesh with a `Mover`, and counts them again in every frame. `HordeManager.engage` asks it before a native starts to fight, so passers-by go on once a unit that closes the way is full. A few natives look around and a few paths are searched per frame, however many there are.

### Horde rendering/perf
- Horde units are data (position, health, state) driving `MultiMeshInstance3D` transforms — not one scene-tree node per unit — to keep hundreds/thousands of units cheap.
- `HordeManager.MAX_UNITS` is 5000. Above `MOVED_AT_ONCE` (600), enemies take turns and move by a longer step. All attackers find enemies through a grid of buckets, never by going through the list.
- Moving enemies in threads was tried and was no faster, because GDScript threads wait for each other. So what all of them do in every tick is in C++. `Swarm` holds the numbers of every native (`SwarmBody`, which `HordeUnit` extends by way of `FlowBody`), and `FlowCore.move_swarm` moves all of a type in one call. `Swarm` also runs the clocks of the weapons, finds targets for natives and towers, moves the thrown and the dead (`FlightCore`), and writes the pictures for the graphics card. GDScript goes through those that something happens to: who strikes, shoots, mends, bursts or dies.
- **A native that attacks a building** looks for a better target every 8th tick, or when it can strike, not in every tick.
- **`max_physics_steps_per_frame` is 2** (was 8). Once a tick takes longer than 16 ms, Godot makes up for lost time with more ticks per picture, which makes the next picture later still. With 8 that ended at 3 to 6 pictures per second. With 2 the game slows down instead.
- `PoseModel` and `AttackAbility` have twins in `swarm.cpp`, for the pose of a native and for what a weapon reaches. Change both, or natives are drawn or strike differently from what the scripts expect.
- Only those on screen are handed to the graphics card, except while paused, when the camera may go anywhere without another step.
- Tasks in the `WorkerThreadPool` that Godot itself has to wait for are high priority. If low-priority ones fill the pool, baking the navmesh waits for them.
- Combat/AI logic operates on the data layer; only a lightweight logical object exists per unit, no heavy per-unit scene nodes.

### Telemetry
- `Telemetry` (`scripts/telemetry/`) puts a `TelemetryMark` behind every system, and the time between two marks belongs to the system between them. `TelemetryView` (F4) shows it, and `telemetry/*.jsonl` has every second of the last 20 runs. How to read those is in [its rules](scripts/telemetry/CLAUDE.md).
- `scenes/benchmark.tscn` plays the same scenes every time and prints what they cost. `scenes/siege.tscn` is one long fight of 5,000 natives against 50 towers.
- On 2026-12-31, on the cloud machine, a siege by 5,000 took 16.8 ms of scripts per tick, with single frames of 130 ms and more. Now it takes 10.4 ms and 32 ms at worst, and one by 3,000 7.2 ms (was 12.5). What helped: the interface showed the resources anew for every kill (0.7 ms each), splashes went through everybody in a crowd after their force was spent (`AttackAbility.LEAST_SPLASH`), a wall looked at all who had hit it lately for every blow, and `BuildGrid.buildings_around` looked at every cell instead of squares of four.
- On 2026-12-30, a siege by 3,000 on a gaming PC (i7-13700K, without a window) took 48.8 ms of scripts per tick before `Swarm` and 12.3 ms after, the towers 24.4 and 1.2 ms. The game ran at 36% of its speed before, and at full speed after. That was before thrown natives moved to C++ too. The graphics card took 5.4 ms per picture. Single frames of 55 to 61 ms were left.
- On 2026-12-28, on a slow cloud machine, scripts took about 0.6 ms per frame without natives, 8 ms with 2,000 on their way, and 24 to 30 ms with 2,000 in a fight. Before the ten changes of issue #45 it was 1, 19 to 25, and 32 to 41 ms. In a fight, about 11 ms are moving and fighting and 7 ms handing them to the graphics card.
- The picture has 1.4 to 2 million triangles and 2,400 to 2,900 draw calls, before those changes 2.7 to 3.3 million and 3,300 to 4,400. How long a real graphics card takes for it was not measured.
- **A larger map** (`BuildGrid.GRID_SIZE`, tried with the same number of natives) barely changes the time of a frame in the scripts. What grows with its area: making a flow field, in the background, the navmesh, starting a run (4 s at 192 cells, 6 at 288, 10 at 384), and the ground in view when zoomed out. The start was measured before flow fields and the ground became much cheaper. `WeatherMaps` covers only 288 cells.

### Records of fights
- **Planning** cost more than a wave of 800 on Evan's PC (recorded 2027-01-01: 7 to 8 ms per frame for the arrows of the route preview, and 15 ms each time a drawn wall moved by a cell). Now `RoutePreview` makes the arrows in the background, once per route, and `route_arrows.gdshader` moves them. In the cloud, the arrows went from 0.62 to 0.01 ms per frame, moving the end of a wall from 9.3 to 4.5 ms, and the worst step of a large circle from 51 to 19 ms.
- `FightRecorder` (`scripts/records/`) writes who hurt whom, where everybody was and what was built, for every run the player starts, into `telemetry/fights`. An hour of play took about 0.3 MB when tried with waves of up to 860 natives. All records together stay below 100 MB, and the oldest go first (`RecordFolder`, which does the same for `Telemetry`).
- `HordeManager`, `UnitManager` and `Fire` report every hit. `KillCount.by` and `HordeManager.attacker` say who did it. It made no difference that could be measured with 2,000 natives in a fight.
- `scenes/records.tscn` lists the runs with every wave, tells the course of one, and draws it on the map.

### Building placement
- Grid-snapped placement — simplest to reason about, fastest "is this navmesh-legal" checks.
- `BuildArea` keeps which cells are in the building area: the union of the `TerritoryAbility` of all buildings that stand. `BuildingPlacer` asks it, and `BuildAreaPreview` hands the same cells to `ground.gdshader`, one pixel per cell, as does the minimap. The three values of a pixel are in both `BuildAreaPreview` and the shader's `area_at`.
- Sealing the map is allowed: enemies then break through the weakest point. `BuildingPlacer._site_problem` has everything that does stop a placement.

### Abilities
- `BuildingData`, `UnitData`, `EnemyData` and `SceneryData` all extend `EntityData`, which has a material and a list of `Ability` resources (`scripts/abilities/`). An ability holds only settings, shared by everything of the type.
- Systems do the work for whatever has the ability: `TowerSystem` (buildings that attack), `WalkingBuildings` (buildings that move), `BuildingPowers` (buildings that heal or stomp), `UnitManager` (units), `Economy` (income, supplies, Intelligence, upkeep), `Construction` (workers, also for `Repairs`), `Vision` (sight), `Elevators`, `Lowering` (walls that can be lowered), `NativeBuildings`, `Gathering` (units that gather, and the nodes they bring it to), `Forestry` (woodcutters), `Training`, `HordeManager` (enemies) and `Terrain` (scattered things that block). State during play is kept there, in `Weapon` and `Mover` objects for attacking and moving.
- **Who beats whom**: `EntityData.role` says what somebody does in a fight, and `AttackAbility.force_on` how much more or less its attack does to that, from the `to_...` columns. Only blows and shots between units and natives ask for it. How fights between equals end is in `matches.csv`, which the game doesn't read.
- **Combat numbers** are in the tables in `resources/combat/`. `CombatTables` puts them into the data files when a run starts, or before the Handbook is written, and keeps those in memory, so that every `load` gets the same ones. A script that reads such a number without a run or the Handbook calls `CombatTables.ensure()` first. The Godot editor shows defaults for them.
- Whether a shot reaches its target is decided by `AttackAbility.can_reach`, for buildings and units alike. `RangeOutline` draws the same rule on the ground.
- A squad is one `PlayerUnit` with a `Squad`, whose members have a position, a place in the line and a `Weapon` each. Only the leader finds paths; members follow the way it took. Twelve squads took about 1 ms per frame on the slow cloud machine, and more in the middle of a crowd of 2000 enemies.
- The health of a building when nothing is broken is `BuildingData.full_health()`, which counts what has been researched. Don't use `max_health` for a building that is there.
- **Upgrades of units** are `UnitUpgradeData`, a kind of `TechData`, so `Research` works them out like any technology, in whatever building has a `ResearchAbility`. `Progress.parts_of` keeps the parts of a type with its upgrades worked in, as copies, and `UnitData.find_ability` asks that. So `AttackAbility.of(unit.data)` is always right, and data files never change. `PlayerUnit.refresh` hands what it keeps for itself on to a unit that is there.
- What an upgrade adds to a look is in the same model, as `graft1_walk_00` and so on. `PoseModel.show_grafts` puts it into the mesh of each pose, so it costs no more to draw.
- **What a hit does besides damage** is a `HitEffect`, set as `on_hit` of an attack, in an `AuraAbility` or in an `Element`: slow, mark, corrode, stun, poison, jump on, drag or frighten. `HordeManager.affect` gives it to a native. `SwarmBody.recover` in C++ counts it down and lets poison work, and a slowed native gets less time per tick, so that it does everything slower. `Swarm.step` hands back those whom poison killed or let go, for `HordeManager._look_at_poisoned`. Who poisoned one isn't saved.
- **Elements** are files in `resources/elements/`: what a hit does (`hit`), what the spikes of a wall do (`near`), a color, and what it looks like (`arcs`, `icicles`, `flakes`, `cloud`), which `Shots` draws. What stays for seconds has a `MultiMesh` of its own there, so that a large fight doesn't push it out. `AttackAbility.elements`, `ThornsAbility.elements` and `ImprovementStep.element` name them, and nothing asks which one it is. Read the effects with `of_hit` and `of_near`, which have the faction's small modifiers worked in (`HitEffect.grown`). An effect that `jumps` is up to `HordeManager.strike`, once per shot, and `leap`; the others come with the damage to each. Who resists is in `Substance` (`is_poisonable`, `conducts`) and `HitEffect.slows_heavy`. `HardGround` marks the cells beside spikes, and `Swarm.touch` works on whoever is there. Tints are bits in the fourth number of a native's custom data, which `building.gdshader` reads.
- **When two elements meet**, that is a `Reaction` in `Creed.reactions`: what a native suffers from (`state`), what is then done to it (`trigger`), and what comes of it. `HordeManager.react` is told of each trigger, by `affect`, `shock`, `damage_unit` and `BurningBodies`, and `_let_react` carries them out at the end of the tick, at most 40 of them, the rest in the next. So no crowd changes while somebody goes through it, and a chain takes ticks, not a deep call. Jumps to slowed natives are `Creed.slowed_jumps`, in `leap`.
- **Improvements with the same `slot`** take each other's place, and their buttons share a page (`BuildingActions.SLOTS`).
- **What units do by themselves** besides fighting is in `UnitTraits`: auras, packs, frenzy, leeching, doubles, getting up again, landing and seeds. `UnitManager` tells it when somebody looks around, is hurt or kills.
- Every unit and building has a `KillCount`. It goes along with each attack, from the `Weapon` or whatever else hurts natives, down to `HordeManager.damage_unit`, which adds to it.
- A sweep is an `AttackAbility` with an `arc` and a `wind_up`. `Weapon` keeps the time, `HordeManager.sweep` hits and throws everybody in the arc when it lands, and `SweepMark` draws it. One with a `look` is a blast, drawn by `Shots.fan` instead. With `follows_target`, `UnitManager` turns it until it lands.
- To ask a type for an ability, use `AttackAbility.of(data)`, which gives null if it has none. Don't check a type's id.
- A walking building is lifted off `BuildGrid` and settled again on arrival (`building_lifted`, `building_settled`). In between it keeps its health and stays registered. Walking buildings find their way with A* on the grid, because the navmesh only fits things as small as a native.
- `Selection` keeps `buildings`, `units` (enemies) and `own_units`, of which only one has anything in it, except that buildings that can walk (`walkers()`) go together with units. `building`, `unit` and `own_unit` are the one that leads, whose type decides which commands show; Tab changes it. What only fits one type, such as training and upgrading, goes to `leading_buildings()`, and everything else to the whole list.
- Keys are read in `main.gd`: first those that always work (`_press_general_key`), then the letters of the buttons that show (`_press_button_key`). The camera's keys are actions in `project.godot`.
- `UnitOrders` turns buttons, keys and clicks into orders for the selected units, and takes them off their work first (`dismiss` in `Construction`, `Forestry` and `Gathering`). `UnitManager` carries them out. `PlayerUnit.order` is the last order, and `takes_work` says whether a system may give the unit work. Orders given with Shift wait in `PlayerUnit.queued`, and `UnitOrders` hands out the next one when the unit has nothing left to do.
- `Formation` sorts a group into rows by the parts of its units, and gives each a spot behind the clicked one. `UnitOrders` makes one per order. Its `March` is what they share on the way, walking buildings included: `guide` compares how far everybody still has to go, sets `Mover.held` and `Mover.pace`, and `together` is the `Travel` that all of them can take, so that they go around things on the same side.
- `Passing` belongs to a `March`. When `March` finds somebody who is less far ahead of those behind it than its row says (`_find_late`), that one goes at its full speed and looks for a free lane, and those in its lane make room. Each unit chooses when it looks around (`choose`), so a big group doesn't cost everything in one frame. `UnitManager._step_aside` moves them, if `NavManager.is_open_line` finds room, and has them look for a new way afterwards. Side steps stay slower than walking, or somebody could circle a spot for ever.
- `Queueing` belongs to a `March` too, and takes over close to a passage (`Shelter.width_at` up to `NARROW`). It sorts those who go along together by row and sets how fast each may go (`paces`), from how far it is behind all who go before it. Everybody's way is measured to the middle of all their goals, because each has a place of its own. Whoever is inside takes over the turn of those stuck behind it (`_find_turns`), or both would wait for each other. It is worked out again at every look, so nothing of it is saved. `UnitManager._separate` doesn't push those who wait (`is_waiting`) into the passage.
- `Shelter` finds places on the same side of the walls. It spreads out from the spot over free cells, and going into a gap counts as `GAP_COST` more cells. `Formation`, `StandPlanner`, `WalkingBuildings` and units that gather at a flag use it.
- `Gathering` finds deposits by spreading out from the node over free cells, so the first it meets is the shortest walk. It stops there, which takes well under a millisecond near deposits, and about 230 ms if it has to go over the whole map in vain. Answers are kept until something is built, cleared or claimed. The preview while placing asks the same function.
- `BuildHistory` keeps the undo and redo steps. It puts a building back as a site with its work already done, so it returns through the same signals as any finished building.
- A placed building is first a site on `BuildGrid` (`site_added`, `site_removed`), and `Construction` sends workers to it. `building_registered` only fires once it is finished, so systems never see unfinished buildings. Its node stays the same, and `BuildGrid` doesn't count it as a building until then, so the navmesh and the enemies ignore it.
- `BuildingData.can_carry` lists what can be placed on top of a building, such as towers on a wall. `BuildingPlacer.mount` makes that an upgrade if the building stands, or changes the site (`site_changed`) if it doesn't. The node stays the same, so `BuildHistory` keeps its entry.
- `Upgrades` swaps a building's data for that of its next level (`building_upgraded`). A system that keeps something from the data must listen to that.
- `Improvements` takes single things about a building further (`BuildingData.improvements`, `building_improved`). The levels are kept on the building's node, together with a copy of its `AttackAbility` that has them worked in. For a building that is there, ask `Improvements.attack_of(building)`, not `AttackAbility.of(data)`. For how fast its gatherers are, `Gathering` asks `Improvements.gather_factor_of(building)`, and for how much it brings in by itself, `Economy` asks `Improvements.income_factor_of(building)`.
- Every enemy type needs a `MoveAbility` and an `AttackAbility`. How it flows and what it drops stays in `EnemyData`.
- Rules about combat that several kinds share are in the parts: `AttackAbility.can_reach` (range, high ground, cliffs), `damage_to` (types of damage and armor), `share_at` (an attack that weakens with the distance, also only for the player's side), `splash_share` (a blast that gets weaker outwards and with everybody it hits, for the player's side only), `goes_through` (a tower's shot that goes on through those behind its target, in `HordeManager.go_through`) and `climb_force`.
- `Price` is what something costs: resources, supplies, time and upkeep. Buttons, tooltips, decree cards and the top bar all show the same one, drawn by `PriceRow` or `ConsoleButton`.
- A tooltip is a `Tip`, which `TipSlip` draws. `HUD._attach_tip` takes a function that makes it, and `Facts` works out its rows from the parts of a type, so a new part with a number worth comparing gets its line in `Facts.numbers_of`.
- `StatTiles` shows what one selected unit, tower or walking building can do, a tile for each of its parts that has a number worth comparing. A new part gets its tile in `_other_stats`, or a line in `Facts.other_ways` if it is another way of doing damage. It finds the improvement for a stat by what its steps change, so a new one needs no code there.
- `GameMenu` is the menu during a run. It steps aside for the windows it opens, and must be closed with `leave` before the scene changes, or the next one would start paused.
- The interface size is `content_scale_factor` of the window (`Settings`), lowered further in ultrawide windows. `UiArt` draws its letters again when it changes.
- `SelectionIcons` shows a selection of several things, from `Selection.subgroups()`. A click goes through `HUD.selection_picked` to `Selection.pick`.
- A group under a number (`Selection.keep_group`) also remembers the cells and ids of its buildings, so that one built again in the place of a lost one belongs to it.
- `IconStudio` takes a picture of each model at the start and hands it to `UiArt.set_icon`. What has no model, and headless runs, use the painted icon from `IconArt`.
- `ScreenGlass` draws the lines and the reflection over the screens of a `FramedPanel`, and `scripts/ui/phosphor.gdshader` turns the portrait into green dots. `UiArt.on_key` makes a one-colored version of an icon for keys, once per icon, but not of `IconArt.THINGS`.
- `PixelFont.fill` draws the letters for the pixels of the window, so that all strokes are equally thick at any size. `UiArt` fills the fonts again when the window's scale changes.
- `BuildingActions.of` works out what a building can be told to do from its parts. The HUD draws a button for each result, and `main.gd` carries it out by its type.
- A material is a `Substance` (`resources/materials/`), because Godot has a `Material` of its own. Kinds of ground have one too. `EntityData.made_of()` says what a building, unit or local is made of: `MadeOf` looks it up in `made_of.tres`, which `art/made_of.py` measures from the models after every export. Rules ask for a property, such as `is_liquid` or `flammability`, not for the material.

### Waves
- A `WaveSchedule` (`resources/wave_data/`) has the rules, and a `WavePlan` makes the waves of a run from it, the seed and the danger. A wave is always the same when it is asked for again, so the preview can show the next one. `WaveSpawner` counts the seconds until the first contact, and `set_wait` then moves all waves ahead by them, once. A `WaveOption` with an `always_share` is in every wave from `always_from` on, whatever is picked, and what `MissionData.presses` puts on top goes only to those and to leaders (`WavePlan._press`). One with `leads_every` comes in numbers that go by how often it led in this run (`first_leaders`, `more_leaders`), not by how strong the wave is.
- The `GameMode` adds light troops on top of the schedule (`more_light_troops` and what follows it) and says whether waves can be called (`WaveSpawner.call_next_wave`). So one kind of world has different waves in each mode.

### Progress, missions and government
- `Progress` (autoload) knows the technologies of the run and all bonuses that apply. A system that uses a number asks `Progress.factor(stat)`, and never where a bonus comes from. `Research`, `Government`, the supplies shortage and the faction's assets only add and remove `StatBonus` lists.
- `Government` counts the seconds each policy is in force. `DecreeData.step_after` makes a step of them and `bonuses_at` the bonuses of a step, for the effect, the card and the preview alike.
- `MissionData.mode` is a `GameMode` with the settings `has_fog` and `waits_for_contact`, and `always_wins`, a goal that wins any mission in that mode.
- `RunStats` keeps what `GameOverScreen` tells about a run. `main.gd` reports to it from the signals of the systems and saves it.
- `Mission` measures what the goals of a `MissionData` ask for. A goal is a resource with the numbers and the check.

### Campaign and orbit
- `Campaign` is plain data with rules, saved as JSON in `user://campaign.json` after every change. `SectorScreen` only shows it. `Campaign.begin_new` replaces the saved one. Its seed makes the sector, and the file keeps what happened since. `Campaign.finish` settles an uprising first (`World.uprising`, the mission of the defense), then counts income, and then rolls for the next one with dice of its own.
- `Campaign.offers` are the `DoctrineOffer`s to pick from, each with a doctrine and small modifiers, or only a modifier after an uprising, and `owed` how many more picks wait, by their number of modifiers. `modifiers` lists every pick, so one can be in it up to three times; `held_modifiers` has each once, as the copy that `FactionAsset.at_pick` makes. Such a copy is no data file: `RunSetup` saves its `original` and the number of picks.
- A `FactionAsset` says what it does in `rule`, with its `amounts` in the place of `{0}` and so on. It works through a list of `TypeChange`s, each of which changes or adds one part of some types, and a `Creed`, for what is about the whole world, such as interest. `Progress.bring_assets` has the changed copies of those parts made (`parts_of`), and `find_ability` hands these out, so the systems and what the player sees use the same numbers without knowing of doctrines. The data files stay as they are.
- `Masonry` says what touches or continues a wall and how much health that gives. Ask `BuildGrid.full_health_of` for the health of a building, not its data. `HardGround` marks the cells where the ground itself is hard on natives: gaps, spikes, Markets and what they have trodden. `DoctrineFacts` has what the HUD shows about a building or unit. `WallSpikes` adds the spikes to the model of a wall.
- `Campaign.finish` gets what the run knew and keeps the part that is new in `researched` until `keep` picks one. While that waits, no expedition can leave. `RunSetup.kept` hands the picks to `Progress.bring`, and `Progress.learn_kept` learns those that waited for a level when a building was upgraded.
- With `Campaign.has_tutorial`, `lesson()` is the world whose type and mission are replaced by `CampaignRecipe.tutorial_world`. Others are out of reach until it `was_captured`. `RunSetup.is_lesson` then has `main.gd` make a `Tutorial`, which checks the steps of a `TutorialData`, hands the HUD each as a `PlayerTask` (`HUD.task`) and has the quartermaster talk through `HUD.comms`, a `CommsPanel`. `LandingScreen` and `SectorScreen` show single steps of it.
- `Orbit` moves resources between a run and `RunSetup.stockpile`, which goes back to the campaign when the run ends. A pad with a schedule (`Orbit.set_schedule`) launches the next entry on it that can go, a resource up or down, whenever its rocket is there. Older saved games have only resource ids in it, which all go up. Its buttons are `ShipmentData` with `repeats`, and so are the shipments that leave because of it.
- `CampaignRecipe.shipping_by_ring` is the share of an `ExportGoal` that a ring asks for. It goes from `Campaign.shipping_of` through `RunSetup.shipping`, which is saved, to `Mission.shipping`. It is 1 outside the campaign and in older saved games.

### Handbook
- `Handbook` makes an article for every data file in its `FOLDERS` with `HandbookTexts`, so numbers always match the game, and adds the written ones from `resources/handbook/`. It makes the links itself, by looking for the names of articles in every text.
- `HandbookWindow` and `GovernmentWindow` are `ModalWindow`s: layers above any screen that pause the game and take all keys while they are open. The Handbook can open over the other one.
- `GovernmentWindow` gets how things stand from `Government.state_of`, which also decides whether an order goes through, and what a decree would change from `Progress.factor_with`. What decrees and doctrines give and take is a list of `EffectLine`s, for cards and for articles.

### Shots
- `Shots` draws everything that is fired. `Weapon` and `HordeManager` call `fire` for what hits at once, and `Weapon` calls `launch` for a shell in a high arc, which `Shots` lands after the `air_time` of the attack with `HordeManager.strike`.
- **Blows by hand** show an `ImpactLook`, which `AttackAbility.impact_look` picks: the `impact` of a heavy one, or else the one for its type of damage (`BLOWS`). Those are `is_common`: `Shots` leaves some out where they come densely, so that thousands can't push everything else out of its MultiMesh. `Shots.strike` draws them with the `chips` and `sparks` of the `Substance` that was hit, and `BuildingLook.jolt` pushes the building for a heavy one. The large locals are drawn further back than they stand (`Swarm.stand_off`, `SwarmBody.backed`), by `front` and `arm_length` in `EnemyData`. Rules use `drawn_position`, and only what is drawn at them uses `shown_position`.
- What a shot looks like is a `ShotLook`, the `look` of an `AttackAbility`. The files are in `resources/shot_looks/`. It decides nothing.
- Flashes, streaks, smoke and chunks are instances of one MultiMesh. `shot_bit.gdshader` moves them from when they were made, so they cost nothing after that. The columns of their transforms hold speed, sizes and times, not a real transform. Only eight lights are shared by all flashes.
- `TowerSystem` sends `fired` before it shoots, so that `BuildingLook` turns the turret first and `muzzle` is where the barrel really ends.
- `EyeLook` moves a model with an eye, the Gazer: the eyeball, the housing that follows late, the pupil and its guns, and the shutters, which `TowerSystem` starts with `reloading`. Its sizes must fit those in `art/defenses.py`, and its times those of `shutters` in `art/sounds.py`.
- `TorsoLook` moves a model with a torso, the Gun Tower: the torso, the waist that follows late, the guns, which turn 2.5 degrees to each side by themselves, their places in the row, and the arms. The recoil is in the movement `fire`. The arms have movements of their own (`punch_1`, `flex_1`), which it reads itself, because the player of a model can only do one at a time. `LANE` must be the same as in `art/defenses.py`.
- `GulletLook` moves a model whose neck is its barrel, the Mortar. The shot and all of the loading are in the movement `fire`, which is played faster if the tower shoots faster than that. What depends on the tower is in the script: how far it leans for the distance, how long the neck is, and the bulge around the round. `RING` and `THROAT` must be the same as in `art/defenses.py`.

### Deaths
- `HordeManager.damage_unit` takes the way of the hit, and `strike` passes on that of the attack. Whatever hurts natives should give one, or they fall forwards.
- One who dies on its feet gets a `Flight.fall` and joins `_bodies`, which are only drawn. A type with `splats` in its data bursts instead and leaves no body. 250 bodies cost up to 1.8 ms per step.

- **What dies with a story** goes to `Deaths`. `UnitManager` has one for the player's units, and `HordeManager` one for locals. The `Blow` passed to `UnitManager.damage` (cause, way, and share of the health) and the `DeathLook` of the type decide what happens. The files are in `resources/death_looks/`; `common` and `giant` are used by themselves for units, depending on the size, and `local` and `local_light` for locals, unless a type sets its `death`.
- `Deaths.add_native` returns false for a local that only falls or flies, and `HordeManager` does that as before. It does so for whoever is out of view, and beyond `MOST_AT_ONCE` in one tick, because a volley kills a hundred at once. A local in its throes is dead for the game. The swarm still draws it, from `Deaths.natives()`.
- **Parts that come loose**: the model says at which share of the health lost each part goes (`breaks` in `art/motion.py`), in the third number of `CUSTOM0`. `building.gdshader` hides it from then on, by the harm it is given anyway, and `Deaths.hurt` throws the same part as a piece. Below 0 it only shows from then on, such as the crew under a roof. 1 is for what only the dead lose, such as heads.
- `Pieces` cuts a model up when the first unit of a type comes, and again when a graft is added, which takes a few ms. For locals that happens in the background when the run starts, and until it is done they don't come apart. Models from `art/` consist of closed shells, and shells close to each other become a piece, so no model needs anything of its own. Every piece keeps its place in a `MultiMesh`, so one that lies still costs nothing. A piece and its part hold each other, so `clear` must run before the tree goes, or the game crashes as it closes.
- A `MultiMeshInstance3D` without pieces is hidden. There are hundreds, and even empty ones cost 2 ms per frame. What is asked for every death must not call `load`, not even for a file that is loaded already: that alone took 20 ms when a volley killed a hundred.
- Pictures of units made with the `opengl3` driver have wrong colors. Use Vulkan with `forward_plus`, also in software (`mesa-vulkan-drivers`).

### Fluids
- `Fluids` is what everything wet goes through: `hurt` with every hit and `kill` at death, `leave` for those nobody sees, `burst` for explosions, and `gush`, `drip` and `mark` for bodies in their throes and pieces that fly. How much comes is `fluids` in `EntityData`, from `sizes.csv` or a row of its own. The color is `DeathLook.fluid_of`.
- `FluidCore` (C++) moves it. **Drops** fly until they hit the ground or a wall, and a spurt is a source of drops that pulses. **What lies there** is a layer with four spots to a cell and side, which flows to lower spots until only a film is left, not through closed cells, and dries. It sleeps by tiles of 16 × 16 spots, so only what flows costs something. What comes out of somebody is what ends up on the ground.
- It is shown by two textures, one of the ground and one of what stuck to walls. `fluid.gdshaderinc` reads them for the ground and for `building.gdshader`, which wets walls and feet. A new material that should get wet includes it and calls `Fluids.follow`.
- It is only a look, isn't saved, and no rule may ask it anything. It stands still in a pause.
- 3,000 locals under fire: 0.43 ms per tick, 5,000: 0.51 ms (headless, in the cloud). A whole map in motion, which doesn't happen in play, takes 7 ms per step.

### Explosions
- `Push` is a setting of `AttackAbility` and `BurstAbility`: how fast, how far, and how wide. With an `arc` below 360 it is a blow that sweeps to the front, for `HordeManager.push(at, push, facing)`.
- `HordeManager.explode` throws both sides and sends `exploded`, which `main.gd` answers with an `Explosion` and by shaking the camera. Big ones also shove and rattle it (`CameraSway.blast`), and all upset the drone feed (`DroneFeed.blast`). Call it before dealing the damage, so that the dead fly too.
- `Swarm.settle` gives the locals who fight room of their own, six times a second. It counts how full each cell is instead of comparing neighbors, and searches the cells around those without room. `FlowCore.move_swarm` has those stop who come to a line of full cells that leads to a building. `FlowCore.step` knows nothing of it, so the route preview stays true. In the siege with 5,000 it costs about 1 ms per tick.
- A light unit on an attack-move that finds no room at an enemy which a larger one holds gets `slips_past` from `Crowding`. Until that enemy is behind it, it is treated as on a Move, and after that `has_slipped` has it leave out all those behind it until its next order.
- `Barriers` keeps units wider than a cell out of each other, after everybody has moved. It only does so while one of two is firm (`_is_firm`), or while both stand. Others get through (`_passes`) and just spread to the side (`_spread`), because `March` slows down those in front until the last has caught up, and that one must be able to. Whoever walks gives way to those who fight or stand (`Rank`), and steps back if there is no room beside them. Those who are deep inside each other when a fight begins share the way out (`_parting`). `UnitManager._path_for` leaves out circles around those who are firm and stand, which `WayGrid.find_path` closes only for that one search. Whoever is caught in others without an enemy of its own walks out (`_gets_out`). Nothing of it is saved. With 40 Striders in one group it takes about 1.1 ms per tick on Evan's PC.
- `Crowding` keeps the player's light units from standing in a heap, six times a second. Whoever has stood the longest keeps its place, and up to four of the others look for one at a time. With 200 units in a fight, a look took about 6 ms on the slow cloud machine, which is 0.6 ms per frame.
- `Flight` (in C++, `FlightCore`) moves whoever was thrown, instead of the flow or their path, until they stand again: `HordeUnit.flight`, `PlayerUnit.flight`, or `Squad.Member.flight`. It only looks at the cells when a body gets to a new one. 2000 natives took no longer per step with most of them in the air, and a blast that threw about 100 took 1 ms.
- `Explosion` is drawn by three shaders that work everything out from its age, the arcs of the clods included. The shapes are shared by all.

### Fire
- `Fire` keeps the burning cells and buildings, and makes a step with every step of the weather, twice a second. Burnt trees are cleared in batches every two seconds, because each opening makes the ways be worked out again.
- `BurningBodies` belongs to `Fire` and keeps who is on fire, with a `Torch` for each native, single unit or member of a squad. It hurts them in the same steps and draws their flames in one `MultiMesh`, only on screen. With 400 on fire and in view that took 3 ms per frame in the cloud. It saves the seconds left of each.

### Project structure
```
billions-clone/
  project.godot
  scenes/
    main_menu.tscn         # opens first
    main.tscn              # a run: map, camera and interface
    sector.tscn            # the campaign between runs
    benchmark.tscn         # what frames cost, see "Telemetry"
    records.tscn           # reads the records of fights
    buildings/
      town_hall.tscn
      wall.tscn
      tower.tscn
    units/
      horde_unit.tscn       # logical unit, multimesh-driven visual
  art/                      # scripts that make the models (Blender) and the textures
  native/                   # C++, with the built libraries
  docs/progress/            # clips of the game over time, and the script that films them
  release/                  # makes the version for other people
  media/                    # longer videos
  scripts/
    abilities/              # what buildings and units can do
    progress/               # technologies, decrees and bonuses
    missions/               # goals of a run
    campaign/               # the sector and what lies in orbit
    comms/                  # somebody talks to the player
    tutorial/               # what the quartermaster teaches on the first world
    debug/                  # debug mode
    effects/                # the comic look and outlines
    fire/
    help/                   # the in-game handbook
    economy/
    map/                    # making maps, terrain, trees and rocks
    navigation/             # ways of enemies and units, elevators
    saves/                  # saved games
    settings/               # what the player sets about the game itself, and the drone feed
    vision/                 # fog of war
    hordes/                 # enemies, waves, their buildings
    buildings/
    units/                  # the player's units, training, armies
    weather/
    sound/                  # what the player hears
    telemetry/              # what takes the time of a frame
    records/                # who hurt whom, for balancing
    ui/
  resources/
    models/                 # written by art/, don't edit
    textures/               # the same
    sounds/                 # the same
    music/                  # the same
    sound_data/             # what is heard when, and how it is mixed
    combat/                 # tables with the combat numbers of everything
    building_data/          # .tres resource files: cost, footprint, abilities
    improvement_data/       # what can be upgraded about a building, step by step
    enemy_data/             # stats and loot
    unit_data/, unit_upgrades/
    shot_looks/, death_looks/
    handbook/               # articles written by hand
    civilizations/          # who the natives of a world are: people, buildings, names
    native_buildings/, native_groups/
    travel/                 # ways to move
    map_data/               # starting resources, and how maps are made
    materials/              # wood, rock and so on, with their properties, and how much of each a model shows
    scenery/                # what is scattered over the map, and its meshes
    terrain/                # kinds of ground
    wave_data/              # rules that waves are made by
    tech_data/, decree_data/, command_data/, mission_data/, game_modes/, tutorial_data/, speakers/
    campaign_data/, world_types/, infrastructure/, doctrines/, modifiers/, fire_data/
    weather_data/           # wind, clouds and rain
```

## Releases
- `bash release/build.sh` makes `build/TerrorTopia-<version>-windows.exe`, which unpacks itself with a part of 7-Zip, on Linux from the last commit, with Godot's release template, so without debug checks and the "(DEBUG)" in the title. It stops if Godot reports an error. The version is `config/version` in `project.godot`, which has to be raised by hand, with the commit behind it. Records of fights have the same one.
- Next to the game lie the library of `native/` and a `dinput8.dll` made from `release/dinput8.c`, which skips the joystick search like `skip_joystick_search.ps1` does for the source.
- **`user://` is in two places.** The exported game uses `%APPDATA%\Quadrillions`, from the name of the first release, so that whoever has that one keeps their saved games. From the source it is still `%APPDATA%\Godot\app_userdata\Billions Clone`, from the game's first name, so that Evan's saved games and settings stay. Both are set in `project.godot`, the first for the feature `template`.
- An exported game only holds what Godot imports. A script that reads another kind of file from `res://`, or lists a folder there, works from the source but not in a release. `Handbook._files` shows how to list one.
- **The models are saved without Godot's compression** (`release/uncompress.gd`), because their poses are nearly the same and 7-Zip packs them much better: 99 instead of 234 MB to download, but about 840 instead of 360 MB unpacked.
- **Publishing** is up to Evan, each time. It takes one step: [Run workflow](https://github.com/ergooding/quadrillions/actions/workflows/release.yml), or `gh workflow run release.yml -f notes="..."` on Evan's PC. `.github/workflows/release.yml` builds `main` with `release/build.sh`, unpacks and starts the result on Windows without a window, publishes it as a pre-release, and then runs `release/raise.sh`, which raises `config/version` and writes the release into the landing page. Notes are optional, one line for each thing; without them it lists the commits. `release/notes.md` is what stands below them in every release. For a larger step than the next point release, give it a version.
- **A push that changes how releases are made** runs the same without publishing. The cloud can't start the workflow or create releases, but it can see the runs. If GitHub Actions is down, `release/build.sh` and `gh release create` on Evan's PC still work.
- **The landing page** is https://ergooding.github.io/quadrillions/, which GitHub Pages serves from `docs/` on `main`: `docs/index.html` with its pictures and fonts in `docs/site/`. The clips of the progress section are in `docs/site/clips/`, each an `.mp4` with sound and a `.webp` shown before it plays; "New in" there names the version it was written for, so change both when a release brings something worth showing. So a push changes it within minutes, and everything else in `docs/` can be read there too. Its buttons find the newest release by themselves, but only if the file ends in `-windows.exe`. The version written in it is for whoever gets no answer from GitHub.
- **The game updates itself** (`scripts/updates/`), only as a release on Windows, never from the source. It asks GitHub for the list of releases, pre-releases included, and takes the highest number above its own. After the player's click it downloads the file into `.terrortopia-update` in its own folder, compares the SHA-256 with GitHub's, lets the file unpack itself there with `-y`, moves its own files to `old` and the new ones into their place, starts the new version and quits. Windows allows moving a program that runs, so there is no second program. If a file can't be moved, all go back. The next start deletes the folder.
- **What versions out there rely on**, so don't change it: a tag such as `v0.4.0`, a file ending in `-windows.exe` that unpacks itself with `-y` into a folder `TerrorTopia` beside it, with all files directly in it, among them `TerrorTopia.exe` and `TerrorTopia.pck`. And the repository's name. 0.3.0 and older don't look for updates.
- **As soon as a release is published, everybody who starts the game is offered it**, so try it before.
- `art/icon.py` paints the icon.

## Assets
- Trees, rocks and the clutter of the ground, all buildings and all units are models, and so is the stand-in for a new building that has none yet. Blender scripts in `art/` write them to `resources/models/`; see [art/CLAUDE.md](art/CLAUDE.md). Godot must import them once (`--import`), which `play.ps1` does.
- All of them share `building.gdshader`. It also cuts a building off at the height it has been built to, which is the whole build animation.
- **The comic look** is in `scripts/effects/cel.gdshaderinc`, which gives a shader its `light()` in hard steps. The shaders of models, plants, the ground and the clods of explosions include it, and a new lit shader should too. `Outlines` is one sheet over the window, and over each portrait, that finds lines from depth and normals, about 0.25 ms per frame at 1600 by 900 however many units there are. It tells models by their `ROUGHNESS`: at most `OUTLINED` for units and buildings, `SCENERY` for trees and rocks, which get lines too but may be covered by mist, and 1 for what gets no lines, such as grass. Portraits have the light but no lines.
- **The four materials**, metal, wood, cloth and clay, are in `scripts/effects/materials.gdshaderinc`, which `building.gdshader` includes before the comic light. A model says per color which tile of `made.png` it shows, from 100 on, and the tile decides how it takes the light. 254 in its place is a hole, which takes none. Flesh and bone are the one thing that light runs over softly instead of in hard steps (`CLAY_STEPS`). Metal mirrors a painted sky, horizon and ground that cost nothing to draw, not the real surroundings. Everything is still one material.
- **Textures** are three files. `art/materials.py` paints `made.png` for everything made or alive, and `art/textures.py` paints `skins.png` for nature and `ground.png`. Each is a `Texture2DArray` with a tile per kind of surface, about 28, 2 and 6 MB on the graphics card, so all models still share one material and are drawn at once. A tile says what to multiply a color with, 128 being 1, and its alpha is light. A model stores its tile in the alpha of its colors and the spot on it in `CUSTOM0`. Code that builds a mesh out of a model must copy both, as `Pieces` does. The tiles of `made.png` hold which way the surface leans in red and green, what to multiply the color with in blue, and wear in alpha. For hides alpha is where the color turns dark (`MARKED`) or pale (`PALER`). `BuildingLook.SKINS` and `BuildingLook.MADE` are the textures to give to a material with `building.gdshader`, and `swaying.gdshader` only needs the first. In the cloud, without a graphics card, a frame took about as long as before; it wasn't measured on a real one.
- **What the feed shows in place of the world**, the title and the map of the sector, is on a layer below it from `DroneFeed.make_picture_layer`. Clicks there go through `TubeGlass` as well.
- **The drone feed** is one pass over the finished picture, `scripts/settings/drone_feed.gdshader`, so it costs the same however much is in view, and nothing while it is off. The afterimage needs a copy of the window at half its size, in a `SubViewport` that holds the frame before. `DroneFeed` moves it between a layer below the interface and one above it. The shader bends the picture near the rim, and `TubeGlass` has the same formula, and its inverse, for clicks and for labels over the map.
- Damage is drawn by `building.gdshader`. Buildings get it from `BuildGrid.health_changed` through `BuildingLook.show_harm`, in steps, so that all with the same color, step and pattern share a material. Units and enemies get it from `PoseModel.put`, as numbers of each one. Anything new that changes the health of a building must emit `health_changed`.
- Units and enemies are flipbooks: a mesh per pose, and one `MultiMesh` per pose in `PoseModel`. Buildings, of which there are few, have parts that glTF animations move, and `BuildingLook` advances those itself, so that they stop with the game. No skeletons and no nodes per unit, so 2000 cost no more than the capsules before.
- `CrowdShade` draws a soft spot for each of them into a picture of the map from above, and the shaders of the ground and the models look it up. The lower and deeper in a crowd, the darker. It costs about 0.6 ms for 2000.
- **Sound** is made of a few players, however many fight: 36 voices for what happens once, four crowds and two more for the direct feed, with four loops each, two of them from the `Civilization` of the map, and one for alerts. An `EntityData` can name a `SoundSet`, which says how its kind sounds. `HordeManager`, `UnitManager` and `Shots` report to `BattleSound`, which adds up what happens within 0.06 seconds in the same place. The natives are counted a few per frame. It takes about 0.4 to 0.6 ms per frame with 2000 of them on a slow cloud machine. Players stand on a small arc around a listener far below the map, so that Godot only decides left and right, and `SoundEar` how loud something is. `SoundMixer` makes the buses in code. The direct feed has three of them, for near, middle and afar. `MusicTurns` plays one of several pieces, for `BattleMusic` and for `MenuMusic`. Its `PiecePlayer` runs all layers of a piece at once with an `AudioStreamSynchronized` and only changes how loud each is. The files in `resources/sounds/` are made by `art/sounds.py`, those of guns, marches and footsteps with `art/stacker/`.
