# Design Brief (working title TBD)

## Reference points (not a clone)
- **We Are Billions**: horde-based tower defense economy, escalating "Big Wave" tension, permadeath-per-map stakes.
- **Warcraft 2 (elevated)**: tiered base building, resource gathering, build queues, unit production — pushed further architecturally/visually than WC2's era, but same DNA.
- **The original hook**: your city's building placement *is* the maze. There are no dedicated TD lanes — chokepoints emerge from where you build (or don't). WAB already does a version of this with walls; this game leans harder into it as the central mechanic, not a side effect.

## Setting
Rim worlds at the edge of an expanding sci-fi society. The settlers take organic parts from the native populations and build grotesque abominations out of them to protect the new settlements.

## Resources
| Resource | Used for | Comes from |
|---|---|---|
| Money | Building, training, research | Town Hall, passively; more buildings later |
| Stone | Building, research | Extraction (Stone Cutter, next to rocks) |
| Timber | Building, training, research | Extraction (Forestry Station, next to trees); clearing dense forest |
| Supplies | Supporting population (a limit, not spent) | Town Hall; more buildings later |
| Organic material | Training, research | Killed enemies |

- **The player should not easily run dry.** Any resource can drop from enemies, scaled by enemy type. Base enemies always yield organic material plus a small amount of one other resource. Deposits never run out, and extraction buildings cost only money, which always comes in.
- Extraction buildings collect from the deposit cells in reach. Building over a deposit covers it, and two buildings never share a cell. Deposits don't block anybody, except dense forest.
- Every unit takes up supplies from the moment it is ordered until it dies. Without room, no more can be trained. Research doesn't exist yet.
- Numbers live in data files: costs and income in `resources/building_data/`, drops in `resources/enemy_data/`, starting amounts in `resources/map_data/`.

## The map
Every run gets a new map of 192 by 192 cells, made from a number. The number is shown while paused, where the player can also type one in to play that map, or start over on a new one. The same number gives the same map and the same streams.

- **Layers**: the map is made in layers, and each reads the ones before it, so that they fit together. `resources/map_data/standard.tres` has the settings.
  1. **Height**: plateaus on five levels, with a cliff or a ramp from one to the next, and level ground around the Town Hall.
  2. **Ground**: cliffs and scree where it is steep, lakes and mire where it is low and wet.
  3. **Forests**: on damp ground, with loose trees at the edge and dense forest inside.
  4. **Deposits**: the trees, and stone beside cliffs. There are always some of both near the Town Hall.
  5. **Native settlements**: three to five, on level ground with many deposits around it, or on flat, firm land by a lake. They keep their distance from the Town Hall and each other, and there is always a way between them and the Town Hall. The better the spot, the more huts.
- **Cliffs, lakes and dense forests are closed** to everybody, the player's units and enemies alike, and nothing can be built on them. So they can be part of a base's defenses.
- **Loose trees** don't stop anybody and can be built over. A Forestry Station beside a dense forest reaches into it. Harvesting never uses trees up. No forest is dense within 18 cells of the Town Hall.
- **Dense forest can be cleared** by woodcutters; see below. That opens it for good, for enemies too.
- **The ground looks finer than its cells**: colors have eight pixels per cell and ragged edges, and hills are smooth curves. While planning, the exact cells and the grid show.
- **Buildings flatten the ground.** A building stands on a level plane, at the median height of the cells under it before anything was built. Over three cells around it, the ground slopes back to its natural height. A line of walls steps down a hill, because each wall has its own plane.
- The shape only depends on which buildings stand, not on their order. Removing a building brings the ground back. The ground is prepared as soon as a site is marked, and a planned building already shows it.
- Flattening never changes cliffs and lakes, so it can't open a way through.
- **High ground reaches further.** Shots go 10% further for every unit of height the target is lower, so 25% for each level of the map. What counts is the height of the ground under both, not of the building. Higher targets are reached as on level ground, and hand-to-hand attacks don't change. The range outline shows the real area, bulging out over lower ground. `height_bonus` in an attack sets how much.
- Height doesn't affect damage, and cliffs don't block shots.

## Main menu and debug mode
The game opens on a menu: a new game, debug mode, or quit. A map number can be typed in for either kind of run. While paused, and at the end of a run, there is a way back to the menu.

Debug mode is a normal run with extra buttons, for trying out defenses:
- **Emitters** are placed on the map and send out enemies at a steady rate, from one every two seconds to 20 a second. Clicking one removes it. Nothing comes out while a building stands on it.
- **Batches** of 10 to 300 enemies set out at once, divided over the emitters. Without emitters they come from the native settlements of the next wave. Sent while paused, they wait until time goes on.
- **The waves are off** until they are turned on, and the timer stands still meanwhile.
- **The Town Hall can't fall**, and there is no victory, so a test can go on. All enemies can be cleared at once.
- The route preview shows the streams from the emitters.
- The map still holds 300 enemies at once.

## Weather
Clouds, rain and wind move across the map. For now they only change how it looks.

- **Three maps**: how cloudy it is, how hard it rains, and where the wind blows. They reach past the edges of the terrain, so weather drifts in from outside.
- **The wind** slowly turns and changes strength. It carries the clouds and rain, turns aside for hills, and is stronger on high ground and in heavy rain.
- **Clouds** come in fronts, with clearer and stormier spells. They build up where wind blows uphill and over lakes, and thin out where it blows downhill.
- **Rain** falls from thick clouds and uses them up.
- **What the player sees**: cloud shadows drift over everything, rain falls where the map says so, slanted by the wind, and trees bend and sway, with gusts running through a forest. The clouds themselves are not drawn, because they would hide the battle. Outlines and markers are never dimmed.
- Weather stands still while the game is paused. The same map number starts with the same weather.
- `resources/weather_data/standard.tres` can change all the settings, which `scripts/weather/weather_recipe.gd` lists.

## Planning and building
Building relative to other buildings only works if the player can see the rules, so what is shown must come from the same code that decides what happens.

- **What closes a gap**: zombies fit through any gap of one cell. Buildings that touch only at a corner are closed, and a post is drawn there to show it.
- **What you see is what you build**: `BuildingPlacer.plan` lists the buildings the next click or drag will place. The preview draws it and placing builds it.
- **Route preview**: while placing or paused, arrows show the streams the next wave will form, in a color per enemy type, as if the planned and unfinished buildings stood. It moves bodies by the same code as the enemies, so it can't disagree with them. If there is no way in, it marks the building they will break through.
- Sealing the map is allowed. Enemies then break through the weakest point.
- **Undo**: Ctrl+Z takes back the last building, whole line of walls or removal, also while paused, and Ctrl+Y (or Ctrl+Shift+Z) does it again. Undoing a placement gives the full cost back, as demolishing does. Undoing a removal costs what the removal returned. The building comes back as it was, damage and flag included, if it was removed less than 10 seconds of game time ago; after that, workers have to build it again. A training queue doesn't come back, because its cost was returned. Buildings the zombies destroyed are skipped.
- **Build menu**: buildings are grouped as Civic (Town Hall, extraction, later economy), Military (Barracks, later factories) and Defensive (walls and towers). `category` in a building's data file decides its page, with up to six buildings each. Number keys press the button in that place, and a building's own letter works on every page. The menu and its keys are only there while no building is selected. Selected units show their orders instead, but the letters still work.
- **Selecting**: a click selects one thing, and dragging a box selects your units in it, or else the buildings, or else the zombies. Shift adds to the selection or takes something out. A double click selects everything of that type in view; every level of a building counts as its own type, and so does an unfinished one.
- **Groups act together**: an upgrade goes to every selected building as far as the resources last, a unit is trained where the queue is shortest, and demolishing is undone in one step. Upgrading and training need buildings of one type and level.
- **Right mouse button**: dragging moves the camera. A click without dragging stops placing, sends off the selected buildings that can walk, or moves the flags of selected buildings that train units. With units selected it is their Move order, or Attack on a zombie; see "Orders".

## Workers and construction
- The Town Hall trains workers, and a run starts with three. They can't fight, and zombies attack them like any unit.
- **Placing a building pays for it and marks its site.** Free workers go there by themselves and build it, also when it was placed while paused. They spread out over the sites, nearest first, and several on one building add up.
- **A right click sends selected workers** to that spot, also while paused. If there is a site within 8 cells of it, they go straight to the closest one. Otherwise they walk there first and then take the closest work, wherever it is. The spot becomes the place where they wait, and sites near it come first, until the Town Hall's flag is moved.
- **A site is not there yet.** It reserves its ground, but it blocks nobody, can't be attacked and does nothing until it is finished. The route preview shows the zombies' way as if every site were finished.
- **Walls and towers go up much faster** than Civic and Military buildings, so that defenses can still be changed during a wave. `build_time` in a building's data file is the time one worker needs.
- Removing a site gives its full cost back.
- Workers need a way there, but can reach over one wall. They can shut themselves in or out.

## Woodcutters
- The Forestry Station trains woodcutters. They can't fight, and take up supplies like any unit.
- **They only clear what the player points at**, because a forest can be part of the defenses. With the station selected, a right click on a dense forest puts its flag there, and all its woodcutters clear the dense forest within 4.5 cells of the flag. A right click anywhere else stops them and calls them there.
- **Woodcutters can also be sent themselves.** A right click on a dense forest has the selected ones clear it within 4.5 cells, apart from their station's flag. A right click anywhere else moves them there, and then they go on with the forest at the flag, if any.
- They start at the edges they can get to and work their way in. Several work on different cells side by side.
- Each cell takes one woodcutter 4 seconds and yields 2 timber, once. The trees are gone after that, so a station that harvested them collects less. `resources/scenery/dense_trees.tres` has the numbers.
- A cleared cell is ordinary ground: units and enemies can cross it, and it can be built on. Loose trees are left standing. Enemies change their ways as soon as a new one is quicker, and the route preview shows it.

## Upgrades
- A building's data file can name its next level, which is a building type of its own with the same `id` and footprint. An upgrade costs resources and time but no workers, and the building keeps working meanwhile. Stopping it gives the full cost back.
- The Town Hall has three levels. Each brings in more money, provides more supplies and has more health.
- Towers have four levels. Each hits harder, reaches further and has more health, and Tower IV also fires faster. A Zombie takes three shots from Tower I, two from Tower II and one from the others.
- Demolishing gives back everything the building cost, its upgrades and one that is going on included. Undoing that brings back the same level.
- While a building is selected, its own actions (training, upgrading) take the place of the build menu. A building without any, such as a wall, shows only Demolish and Cancel.

## How enemies move
Enemies flow to the Town Hall like water down a drain. Every cell has a height, which is how long it takes to get to the Town Hall from there, and enemies run downhill.

- **There are no dead ends.** The flow goes around buildings and through gaps, and always leads on. Buildings are only attacked where every way is closed.
- **Weakest point**: in a closed base, the way in is the one that costs the least time, counting the full health of what stands in it. Damage doesn't change it, so the preview stays true during an attack.
- **Momentum**: enemies take time to turn, so they swing wide around corners. Each type has its own.
- **Terrain**: climbing takes longer, and mire is slow to cross, so streams bend around both if that is quicker. Slopes push enemies downhill, scree the most. Because buildings flatten the ground, they change this too. The player's units don't feel any of it. Each enemy type can feel terrain more or less.
- **Lanes**: every enemy keeps to a lane of its own and swings from side to side, so that a stream is several cells wide instead of a line. `spread` in an enemy's data file decides how wide. After running into something, it goes straight on for a second. The route preview shows seven of the lanes.
- **Seeds**: every run has a new seed, which bends the ways of each enemy type differently. The same seed and layout always give the same streams.
- **Waves come from the native settlements**, which are outlined in red and shown on the minimap. The first two waves come from the one nearest to the Town Hall by foot, the next two from the nearest two, and the final wave from all of them. Nothing can be built on a settlement, and nobody can attack one yet.
- **Time to prepare**: 60 seconds before the first wave, 120 before each of the next three and 180 before the final one, counted from when the last enemy of a wave has set out. `resources/wave_data/standard.tres` has the times, and how many settlements each wave uses.
- Crowds don't spill over to another gap (#22).

## Training and units
- A building trains the units listed in the `TrainAbility` in its data file; the units themselves are in `resources/unit_data/`.
- Up to five units wait in a building's queue. They are paid for when ordered, also while paused, and taking one out or demolishing the building gives the full cost back. If zombies destroy the building, its queue is lost.
- **Flag**: a building's units gather around its flag and guard that spot. Moving the flag moves all of them, and ends whatever they were ordered to do.
- **Guarding**: units go after zombies that come near their post, but not by a long way around walls, and then walk back. Units obey the same walls and gaps as zombies.
- **Zombies don't leave their route for units.** They stop to fight those within arm's reach and then carry on, so the route preview stays true. Units have to stand in the way to hold them up.
- First units, as placeholders: the Mauler fights hand to hand and is tough; the Spitter shoots over walls and is frail.

## Orders
Selected units show their orders in place of the build menu. They work while paused, and go to every selected unit that can follow them.

| Order | Key | What it does |
|---|---|---|
| Attack | K | Then click a zombie to go after it until it is dead, or a spot to go there and fight whatever comes near on the way |
| Move | M | Then click a spot. Units don't stop to fight until they get there. Workers and woodcutters take the closest work there |
| Stop | P | Drop everything and guard this spot |
| Hold | O | Stay exactly here, and fight only what is within reach |

- **A right click** is Move, or Attack if it is on a zombie and any selected unit can fight. Units that can't fight then stay as they are.
- After Attack, Move and Stop, units guard the spot where they ended up. Hold lasts until the next order.
- Workers and woodcutters told to stop or hold take no work until their next order, or until the flag of their building moves.
- Esc or a right click calls off an order that waits for a click.
- **Build**: with workers selected, a fifth button opens the build menu. The letters of the buildings work with any units selected.

## Abilities
- What a building or unit can do is a list of parts in its data file: attack, move, build, income, extract, supplies and train. A wall has none. Any building can have any mix of them, and buildings, units and enemies use the same attack.
- Enemies have the move and attack parts. What is scattered over the map has parts too: rocks can be collected from, and dense trees also block the way and can be felled.
- **Everything is made of one material**: wood, rock, soil, water, metal or flesh. Materials have properties, such as how easily they burn. Nothing depends on those yet; fire will (#27).
- The move part makes a building walk. It is not meant for the Town Hall.

## Walking buildings
- With a walking building selected, a right click sends it there, also while paused. Its destination is outlined, and the route preview shows the zombies' way as if it had arrived.
- **On its way it is off the grid.** The gap it leaves opens at once, and it blocks nobody. It keeps shooting. Nothing can be built on top of it.
- **It needs room for its whole footprint.** A building of two by two can't get through a gap of one. If it can't reach the spot, it goes as close as it can, and it finds a new way when buildings change.
- **On arrival it is an obstacle again**, lined up with the grid. If something was built there meanwhile, it takes the nearest spot it can reach.
- Zombies fight a walking building that comes within arm's reach, like a unit. Once it stands they only attack it if it closes their way, like any building.
- While walking it still earns income, but it collects nothing from deposits and no trained units come out.
- First one, as a placeholder: the Juggernaut, a slow gun platform of two by two that can serve as a gate.

## Core pillars
1. **Every building matters twice** — functionally useful (economy/production) AND physically reshapes horde pathing.
2. **Escalating hordes force periodic "wall audits"** — you must keep re-evaluating your maze as the map and wave size grow.
3. **One map, one life (for now)** — losing your core structure ends the run, echoing WAB's stakes. *(Open question: keep permadeath for the full game, or scope it down — see below.)*
4. **Readability over realism** — even with placeholder art, the player must read "wall," "turret," "economy building," "horde" at a glance from a top-down/iso-ish 3D camera.

## Vertical slice scope (Milestone 0)
Goal: prove the emergent-pathing mechanic is fun before building anything else around it.

- One small bounded map, single horde spawn point ("nest"), single core objective (Town Hall).
- Building roster: **Town Hall** (core, must survive), **Stone Cutter** and **Forestry Station**, **Wall/Barricade**, one basic **Defense Tower**.
- Resource costs gate building placement — just enough friction to make wall placement a real decision, not free.
- One escalating wave sequence: waves spawn on a timer and grow, ending in one "big wave" — WAB's tension arc in miniature.
- Success: survive the big wave. Failure: horde reaches Town Hall.
- **Explicitly out of scope for M0**: tech tree, multiple maps, unit micro/abilities, campaign structure, real art.

## Placeholder art strategy
- Buildings: color-coded primitive shapes (box/cylinder), scaled by footprint, not fidelity.
- Horde units: capsules or low-poly stand-ins, rendered via `MultiMeshInstance3D` for cheap instancing at scale.
- Distinguish by silhouette/color, not detail — this forces the mechanic to be readable and fun on shape language alone, which is the actual test of "cheap art works."
- Every placeholder gets a 1-line note on what it'd become if replaced with licensed/in-house art later — keeps the door open without doing the work now.

## Open questions and decisions
Open questions are [issues](https://github.com/ergooding/quadrillions/issues): what losing a world costs (#19), enemy variety (#7), and what workers do besides building (#21). Choices already made, and why, are in [DECISIONS.md](DECISIONS.md).
