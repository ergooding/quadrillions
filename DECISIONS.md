# Design decisions

What was decided, when and why, newest first.

- **This file** records choices and their reasons.
- **[DESIGN.md](DESIGN.md)** says how the game works, and [TECH.md](TECH.md) how it is built.
- **[Issues](https://github.com/ergooding/quadrillions/issues)** hold what is still open: ideas, questions and work in progress (labeled `in progress`).

Add an entry when a choice is made. If a later choice replaces it, add a new entry and note that on the old one, rather than rewriting it. Entries are Evan's decisions, or suggestions Evan agreed to. Details Claude picked that Evan hasn't confirmed are marked **Unconfirmed**.

## 2026-12-27

### Buildings look like colony machines that get grafted with native parts
The Town Hall starts as a clean machine, a landed ship turned into a seat of government. As it is upgraded, bone and flesh from the natives are built onto it.
- **Why:** Evan picked it out of four directions rendered in Blender ("B growing into D is cool"). No further reason recorded.
- **Not picked:** a painted frontier in the way of Warcraft 2, and a hall that is overgrown from the start.
- **Result:** Blender drafts only. Nothing in the game looks different yet.
- **Unconfirmed:** that the style goes for all buildings and not only the Town Hall, and how each level looks.

## 2026-12-23

### Units take the orders Attack, Move, Stop and Hold
Selected units show these four as buttons, in place of the build menu.
- **Why:** Evan's request, as the standard starting points. More can follow.
- **Result:** in the game, for every unit. This completes #3 and adds to "Right click sends workers to the closest work": Barracks units can be sent now too.
- **Unconfirmed:** the keys, K, M, P and O, because A, S and H are taken; that Move doesn't stop to fight, also with a right click; that a right click on a zombie attacks it; that Attack on a spot fights whatever comes near on the way; that units guard the spot where Stop or an attack leaves them; that workers and woodcutters told to stop or hold take no work until their next order or until their building's flag moves; that workers get a Build button for the build menu; and that walking buildings don't have these buttons yet.

### Everything is made of shared parts and materials
Terrain, trees, rocks, huts and enemies follow the same principle as buildings and units. Everything names a material with properties, so that rules can depend on those. This extends "Buildings and units are made of shared parts".
- **Why:** Evan wants one library of building blocks for everything, and fire later on that spreads through trees and stops at rocks (#27).
- **Agreed:** one material per thing; what is scattered are types with parts, at most one per cell; dense forest is ground with dense trees on it, no longer a kind of ground.
- **Result:** in the game (#26). Nothing plays or looks different yet.
- **Unconfirmed:** what each thing is made of (Tower I and the Forestry Station wood; walls, Tower II and III and the Barracks rock; Tower IV and the other buildings metal; units and zombies flesh; huts wood; scree and cliffs rock; mire soil), and the fire numbers of wood and flesh, which nothing uses yet.

### Detailed rules live next to the files they are about
The main `CLAUDE.md` has the rules for everything and says where the others are. Folders such as `scripts/units/` have a `CLAUDE.md` of their own, for example on how to build a unit out of the shared parts. The ideas behind the rules stay in this log.
- **Why:** Evan wants the instructions for a kind of work to be where that work happens.
- **Unconfirmed:** which folders have one.

### The rules for agents live in CLAUDE.md
Claude Code loads it at the start of every session in this repository. It points to this log and lists the rules that apply to every change.
- **Why:** Evan wants the agents who build things to follow the rules.
- **Unconfirmed:** the checklist to go through before every push, and asking for a design first only for new systems and core mechanics.

### Right click sends workers to the closest work
With workers selected, a right click moves them and gives them the work task closest to it.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game, for workers and woodcutters. Barracks units still can't be sent (#3).
- **Unconfirmed:** "closest" is measured from the click; a site within 8 cells is taken straight away, and otherwise they walk to the spot first; all selected workers go to the same site; woodcutters clear a forest only if the click is on it, so that a barrier is never opened unasked; and a worker sent to a spot without work leaves it again if there is work elsewhere.

### Forestry stations train woodcutters, who clear dense forest
- **Why:** Evan's request, in answer to whether dense forest should stay a permanent barrier. It replaces "they can't be cut down" under "Dense forests block movement".
- **Result:** in the game. The Timber Harvester has become the Forestry Station, and still harvests the trees around it.
- **Unconfirmed:** that the Timber Harvester became the station, rather than there being two buildings; that woodcutters only clear around their station's flag, once the player puts it on a dense forest, so that they never open a barrier unasked; that cleared forest doesn't grow back; and the numbers: 40 money and 1 supply for a woodcutter, 4 seconds and 2 timber per cell, 4.5 cells around the flag.

### Several things can be selected at once
A double click selects everything of the same type that is in view. For buildings the level has to match too.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game.
- **Unconfirmed:** dragging a box selects what is in it, your units before buildings before zombies; Shift adds or takes out; those three don't mix; unfinished and finished buildings count as different; a group acts together (upgrade, train, demolish, right click), but only one of a single type and level can upgrade or train; the range is only shown for a single tower.

### The world looks finer, but cells keep their size
Colors and hills are drawn at a higher resolution, and the exact cells only show while planning.
- **Why:** Evan wants smaller voxels, so that the world looks higher resolution. Smaller cells in the game itself would also change the size of every building, gap and range.
- **Result:** in the game.
- **Unconfirmed:** reading the request as being about looks only, eight pixels per cell, and that the faint checkerboard is gone outside of planning.

### Dense forests block movement
There are more trees, and where they stand dense nobody gets through.
- **Why:** Evan's request.
- **Result:** in the game.
- **Unconfirmed:** that they stop enemies as well as the player's units, that nothing can be built in them, that they can't be cut down (replaced: woodcutters can clear them), and that there are none within 18 cells of the Town Hall.

### A main menu, and a debug mode with emitters and batches
The game opens on a menu. Debug mode, entered from there, lets the player place enemy emitters and send batches of enemies on demand.
- **Why:** Evan's request. No reason recorded.
- **Result:** in the game.
- **Unconfirmed:** the title "Quadrillions" on the menu; that in debug mode the waves start turned off, the Town Hall can't fall, and costs are the same as in a normal run; that batches come from the emitters, or from the settlements if there are none; and the rates and sizes to choose from.

### Weather moves across the map
Maps of clouds, rain and wind change over time in a believable way: the wind carries them, and hills and lakes shape them. For now they only change how the game looks. Clouds block light, it rains, and trees sway with the wind.
- **Why:** Evan's request. "Right now" suggests that weather may affect play later, so the numbers can be read by the game as well as drawn.
- **Result:** in the game (#25).
- **Unconfirmed:** how often it is cloudy and rains, how dark clouds make it, that the clouds themselves are not drawn, that weather stands still while paused, and that there is no sound or wet ground.

### Waves come from native settlements
A new map layer looks for places with many resources around them, or flat land close to water, and puts native settlements there. Waves start from them instead of from the edges of the map.
- **Why:** Evan's request. It also fits the story, in which the natives are where the abominations come from.
- **Result:** in the game.
- **Unconfirmed:** three to five settlements per map, that waves start from the nearest one and use more as the run goes on, that nothing can be built on a settlement, and that settlements can't be attacked.

### More time between waves
- **Why:** Evan's request. No reason recorded.
- **Unconfirmed:** the times: 60 seconds before the first wave (was 20), 120 between waves (was 45) and 180 before the final one (was 105).

### Towers can be upgraded up to Tower IV
Each level has more damage, range and health.
- **Why:** Evan wants towers to be upgraded, and asked for levels up to Tower IV.
- **Result:** in the game.
- **Unconfirmed:** the numbers in `tower_2.tres` to `tower_4.tres`, that Tower IV fires faster, and that every tower is upgraded on its own, with no workers and without needing a Town Hall level.

### A selected building offers only its own actions
The build menu and its keys are gone while a building is selected. Towers have no upgrades yet, so for now they show only Demolish and Cancel.
- **Why:** Evan pointed out that build commands make no sense on a selected tower, which should present only upgrades.
- **Unconfirmed:** the same goes for every other building, including walls and unfinished ones.

### Shots from high ground reach further
How much further depends on how far the target lies below the shooter, so a tower on a hill outranges one on level ground.
- **Why:** Evan wants the height of a tower to count, relative to the terrain.
- **Result:** in the game, and the range outline shows the real area.
- **Unconfirmed:** 10% per unit of height (25% per level), that shooting uphill has no penalty, and that Juggernauts and Spitters get it as well as towers.

## 2026-12-22

### Every run is played on a new, bigger map made from layers
The map is 192 cells per side instead of 64. Height, ground, deposits and spawns are layers that read each other, made by algorithms from a number that can be played again.
- **Why:** the streams of enemies need room and terrain to show, and algorithms can make interesting playing fields.
- **Result:** in the game (#23).
- **Unconfirmed:** all the settings in `resources/map_data/standard.tres`, such as five levels of 2.5 and how common cliffs are. Waves came from the north until settlements replaced the spawns on 2026-12-23.

### Buildings flatten the ground at its median height
A building's plane is the median height of its area before the flattening, and the ground around it slopes back.
- **Why:** Evan's rule for how buildings sit on uneven ground.
- **Unconfirmed:** the slope is three cells wide, the ground comes back when a building is removed, and it is flattened when the site is marked rather than when the building is finished.

### Flattening can't cut through cliffs
- **Why:** cliffs stay walls the player can rely on.

### Every enemy has its own lane
This makes streams wider, and the preview can still show them.
- **Why:** on big maps every stream narrowed to a line. Crowds that push each other would look more like water, but the preview couldn't predict them exactly (#22).

### Height doesn't affect combat yet
- **Status:** replaced for range on 2026-12-23. The rest is open (#24).

### Building can be undone
Ctrl+Z takes back what was placed or demolished.
- **Why:** Evan asked for it as urgent. No reason recorded.
- **Result:** in the game, with redo on Ctrl+Y.
- **Unconfirmed:** that it covers placing and demolishing but not training, upgrades or orders, that a wall line is one step, and that a demolished building only comes back at once within 10 seconds of game time (so that undo isn't a free instant gate).

### Workers build walls and towers, and those go up fastest
The Town Hall trains workers, who build walls and towers. Walls and towers build significantly faster than Civic and Military buildings.
- **Why:** no reason recorded.
- **Result:** in the game. Workers put up every building, not only walls and towers.
- **Unconfirmed:** a run starts with three workers, workers pick their own work, a site blocks nobody until it is finished, and all costs and times.

### The Town Hall can be upgraded, starting with money and population
The first upgrade raises the money it brings in and the population it supports. More kinds of upgrade come later, and the Town Hall will be the way to broader government action.
- **Why:** Evan wants basic functions on the buildings now, and the rest planned in more detail first.
- **Result:** the Town Hall has three levels, and every unit now takes up supplies, so that the population matters.
- **Unconfirmed:** the number of levels, their costs and amounts, and that every unit takes up one supply.
- **Status:** other upgrades and government are open (#14, #15).

### Buildings offer actions that fit them, and towers can be upgraded
- **Why:** no reason recorded.
- **Status:** started on 2026-12-23, see "A selected building offers only its own actions" and "Towers can be upgraded up to Tower IV". The rest is open (#13, #16).

### Progression is a tech tree within a level and captured worlds between levels
A direction rather than a settled design. Within a level, the player advances through a tech tree that can also drive the missions. Between levels, they build infrastructure and capture worlds, with a faction economy above the single world and structures that move resources to and from orbit.
- **Why:** it puts the overall flow between a 4X game and a roguelike.
- **Status:** not designed yet (#12, #17, #18, #19).

### Enemies flow to the Town Hall like water down a drain
Enemies follow a flow with momentum, shaped by walls and terrain. Spawns are named places on the map, and each enemy type has its own seed. This replaces every enemy taking the engine's path.
- **Why:** Evan wanted paths that look like fluid pulled down a drain. Literal gravity would leave enemies orbiting or stuck behind walls, while a flow always leads to the Town Hall or to something to break.
- **Result:** in the game (#20).
- **Unconfirmed:** the two kinds of terrain (mire and scree) and where they are, where the West and East spawns are, and how strongly the seed and momentum bend the paths. Native settlements replaced these spawns on 2026-12-23.

### Path seeds are new each run and shown in the preview
- **Why:** the player can't memorize one perfect maze, but can still plan, because the preview shows the real result.

### Walled-in enemies break through the weakest point
Sealing the base off completely is allowed.
- **Why:** it behaves like water through a dam.
- **Unconfirmed:** the weakest point is judged by full health, not by damage taken, so that the preview stays true.

### Crowded gaps don't spill over to other routes in the first version
- **Why:** the preview couldn't predict it. The idea is kept as #22.

### Buildings and units are made of shared parts
Since extended to everything: see "Everything is made of shared parts and materials".

What a building or unit can do is a list of abilities in its data file, and any mix is allowed.
- **Why:** it allows unusual combinations, such as buildings that walk and attack, and a new ability doesn't add settings to every type.
- **Result:** the Juggernaut, the first walking building.
- **Unconfirmed:** its name, cost and stats, and that a walking building is off the grid until it arrives.

### Military buildings train units
Training started with the Barracks, and further factories come later (#1).
- **Unconfirmed:** the Mauler and the Spitter are placeholders until the abominations are designed (#2). Zombies don't leave their route to fight units, which keeps the route preview true.

### The build menu has Civic, Military and Defensive pages
Civic holds buildings like the Town Hall, Military the Barracks and factories, and Defensive walls and towers.
- **Unconfirmed:** the Stone Cutter and Timber Harvester are Civic.

### Right-drag pans the camera, and right click is for Move
A right click without dragging is kept for ordering units to move (#3).

### Planning shows the grid, the planned walls and the enemies' route
- **Why:** paths change with every building, so the player must be able to build relative to other buildings. Walls were hard to predict and the grid hard to sense.

### The setting is rim worlds of an expanding sci-fi society
The settlers use organic parts from the native populations to build grotesque abominations that protect the new settlements. This idea guides later units, enemies and names.

### There are five resources, and enemies can drop all of them
Money, stone, timber, supplies and organic material. Drops scale with the enemy type. Base enemies always give organic material and a little of one other resource.
- **Why:** the player should not easily run out.
- **Unconfirmed:** supplies are a limit on population, not something that is spent (#4). Deposits never run out.

### The interface follows Warcraft 2 and StarCraft 1, with original art
- **Why:** Evan has always liked that style. All art and the font are our own, with nothing taken from those games.

### The camera can go from overhead down into the action
It rotates, tilts and zooms down to eye level.

### Pausing stops time but not planning
While paused, the player can still build and move the camera.
- **Why:** planning while paused is central to the game.

### Enemy types and waves are data files
Enemies share behaviors instead of each type having its own class.
- **Why:** new types are easier to add, and it suits large swarms.

### No joystick support
- **Why:** Godot's joystick search delayed startup by about 40 seconds on Evan's PC, and the game doesn't use joysticks.

### Work goes straight into `main`
Every change is pushed to the private GitHub repository.
- **Unconfirmed:** new systems and changes to core mechanics start with a short design to discuss.

## Before this log (by July 2026)

These come from the original design documents.

### Where you build is the maze
There are no fixed lanes. Buildings shape the enemies' paths, so every building matters twice.
- **Why:** this is the game's original hook. See "Core pillars" in [DESIGN.md](DESIGN.md).

### The engine is Godot 4
- **Why:** its files are plain text, it handles large numbers of units cheaply, and it is free. See [TECH.md](TECH.md).
