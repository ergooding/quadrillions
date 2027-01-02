# How the game works

What the player sees and can do, as it is in the game now. TerrorTopia is the name for the time being. [ROADMAP.md](ROADMAP.md) says how far along it is, and [DECISIONS.md](DECISIONS.md) why things are the way they are.

## Reference points (not a clone)
- **They Are Billions**: horde-based tower defense economy, escalating "Big Wave" tension, permadeath-per-map stakes.
- **Warcraft 2 (elevated)**: tiered base building, resource gathering, build queues, unit production — pushed further architecturally/visually than WC2's era, but same DNA.
- **The original hook**: your city's building placement *is* the maze. There are no dedicated TD lanes — chokepoints emerge from where you build (or don't). They Are Billions already does a version of this with walls; this game leans harder into it as the central mechanic, not a side effect.

## Setting
The player leads the cult of a monster god, which takes one world after another. Its people belong to many species, and have only one desire: to consume. The cult turns whoever lives there into organic material, and that into grotesque abominations which protect the new settlements.

The locals are civilizations at different levels of technology, none of which travels through space: city-states, kingdoms and industrial nations. They defend their worlds.

## Resources
| Resource | Used for | Comes from |
|---|---|---|
| Money | Building, training, research | Town Hall and Markets, passively; the Levy decree |
| Stone | Building, research | Gathered from rocks for a Stone Cutter |
| Timber | Building, training, research | Gathered from trees for a Forestry Station; clearing dense forest |
| Supplies | Supporting population (a limit, not spent) | Town Hall and Habitats |
| Intelligence | Supporting towers (a limit, not spent) | Town Hall and Habitats |
| Organic material | Training everything but the base unit and workers, research | Killed enemies |

- **The player should not easily run dry.** Any resource that is spent can drop from enemies, scaled by enemy type. The two limits only come from buildings. Base enemies always yield organic material plus a small amount of one other resource. Extraction buildings and their workers cost only money, which always comes in, and a map holds far more than one base gathers. Still, every deposit runs out, so a base has to reach out in time.
- Stone and timber are gathered by workers of the extraction buildings; see "Gathering". Building over a deposit covers it.
- Every unit takes up supplies from the moment it is ordered until it dies; large ones take up more. Without room, no more can be trained.
- **Every tower takes up one Intelligence**, whatever its kind and upgrades, from when it is ordered until it is gone. The Town Hall has 6 at every level, and each Habitat adds 3 Intelligence and 3 supplies. Without room, no more towers can be built.
- **When Intelligence falls short**, because a Habitat was lost or demolished, towers stay, but each does less damage, so that all of them together do as much as those that there is Intelligence for. So nothing is won by demolishing Habitats. It turns red, and its tooltip says so.
- **When supplies fall short**, for example because a Habitat was lost or a policy ended, nobody dies. Units hit less hard, and training, building and extraction slow down, by more the more people go short, up to a floor that is reached when half go without. The supplies turn red, and their tooltip says so. `shortage` in the map data has the numbers.
- **Every gain shows where it comes from**, such as "+6" with the icon of the resource. It floats up over the building or the spot: over the node when a gatherer brings a batch, over the Town Hall and Markets when they pay, over felled trees and finds, and over what is demolished or cancelled when its cost comes back. New supplies show over the Habitat.
- **What kills yield** adds up in a faint counter over the fight instead, one line per resource, which fades once nothing more comes in.
- **A large wave gives little more than a small one.** Up to some strength its natives give all their loot: 2 Gun Towers for organic material, 4, about the second wave, for stone and timber, and 8 for money. Beyond that each gives less, so that a wave ten times as strong gives about twice as much. `full_loot_to` and `loot_falls` in `resources/wave_data/` say how. Natives who aren't part of a wave, such as the guards of settlements and finds, always give all of it, so going out pays.
- **Prices** stand on the buttons and large in their tooltips, with an icon per resource, and red for what is short. While the player points at something or places it, the top bar shows what it would take under each amount. Otherwise it shows the upkeep per minute there.
- **Upkeep**: the Strider and the Juggernaut take money every minute for as long as they live, so an army is weighed against walls, which cost nothing to keep. It is collected every 5 seconds. If there isn't enough money, nobody dies and nothing stays owed, but they do half of their damage until it is paid again. The money turns red then, and its tooltip says what upkeep takes. Units that stand alone and workers have none.
- **Markets** bring in money, but every further one brings in a fifth less than the one before, so that income doesn't snowball.
- **Markets have three levels**, upgraded one by one: level 2 brings in half as much again as level 1, and level 3 twice as much. Level 2 needs Town Hall level 2, and level 3 any of the three ways to level 3. A Market keeps earning meanwhile. The panel says what a Town Hall or Market brings in a minute, with its level, the Markets before it and all bonuses counted in, and while placing one, what it would. `resources/improvement_data/trade.tres` has the levels.
- Numbers live in data files: costs and income in `resources/building_data/`, drops in `resources/enemy_data/`, starting amounts in `resources/map_data/`.

## The map
Every run gets a new map of 192 by 192 cells, made from a number. The number is shown in the menu of the run, where the player can also type one in to play that map, or start over on a new one. The same number gives the same land. Where the locals live on it depends on where the circle goes down, and the streams on where the Town Hall lands.

- **Landing** takes two steps, in every mode:
  1. **The circle.** All of the map is under mist, and only its border shows. The player moves a circle with a radius of 30 cells over it and clicks. It comes down there, and the land inside it is revealed. It can go anywhere where all of it fits on the map, unless there is hardly any open ground in it. A click in the first moment of either step doesn't count, because it was meant for what was there before. The locals only settle then, at least 75 cells from its middle, so that no run starts beside them.
  2. **The Town Hall.** The player places it inside the circle, with an open cell on every side. A click lands it. Holding the button and dragging turns its front to the cursor, and letting go lands it, which it does with roots that strike into the ground one after the other; a right click or Esc before that gives it up. Q and E turn it too. For the spot under the cursor, the screen shows the building area and counts the stone, timber and room of it that lie in the circle, and, unless there is fog, the cells to the nearest locals. Then the Town Hall comes down from orbit, and time starts.

  `landing_radius`, `landing_room` and `landing_spots` in the map's recipe set the limits.

- **Layers**: the map is made in layers, and each reads the ones before it, so that they fit together. `resources/map_data/standard.tres` has the settings.
  1. **Plateaus**: large, completely level areas on five levels, of which the middle of the map has one of its own. Every border between two levels is a cliff.
  2. **Ramps**: straight ways, seven cells wide, up one level. Every plateau is connected to the middle one, and about half of the other borders one level apart have a ramp too. Nothing grows on a ramp or right before and after it.
  3. **Ground**: cliffs where it is steep, lakes and mire where it is low and wet.
  4. **Forests**: on damp ground, with loose trees at the edge and dense forest inside.
  5. **Rock outcrops**: beside cliffs and here and there in the open, with loose rocks at the edge and solid rock inside. If there is little stone or timber near the middle of the landing circle, a solid deposit is added.
  6. **Local settlements**: three to five, or as many as the world of a campaign says, on level ground with many deposits around it, or on flat, firm land by a lake. They clear the ground they settle on, lie at least 75 cells from the middle of the landing circle and keep their distance from each other, and there is always a way between them and the Town Hall. The better the spot, the more buildings; see "Local buildings".
  7. **Territories** of large locals, eight in the wild and one beside about half of the settlements.
- **Ramps are the only ways up and down**, except for elevators and units that climb. Any slope steeper than a ramp is a cliff. Ramps are brown and stony, and can be built on, so they are good places to close or to guard.
- **Cliffs, lakes, dense forests and rock outcrops are closed** to locals and to most units, though all units wade through shallow water (see "Ways to move"), and nothing can be built on them. So they split the swarms, and can be part of a maze.
- **Kinds of trees**: loose trees are broad with flat caps, and dense forests are tall spires. So one can tell from above what blocks the way.
- **Loose trees and rocks** don't stop anybody and can be built over. Dense forest and solid rock are gathered from at their edge. Within 14 cells of the middle of the map only the starting deposits are in the way.
- **Dense forest can be cleared** by woodcutters; see below. That opens it for good, for enemies too. Rock outcrops can't be cleared, only used up.
- **The ground looks finer than its cells**: colors have sixteen hard pixels per cell and ragged edges, without soft blends, and hills are smooth curves. While planning, the exact cells and the grid show. Water keeps its shores and foam, and lines show its exact cells.
- **Buildings flatten the ground.** A building stands on a level plane, at the median height of the cells under it before anything was built. Over three cells around it, the ground slopes back to its natural height, but not beyond a cliff or a lake: a tower on a cliff leaves the ground below alone. A line of walls steps down a hill, because each wall has its own plane.
- The shape only depends on which buildings stand, not on their order. Removing a building brings the ground back. The ground is prepared as soon as a site is marked, and a planned building already shows it.
- Flattening never changes cliffs and lakes, so it can't open a way through.
- **High ground reaches further.** Shots go 10% further for every unit of height the target is lower, so 25% for each level of the map. What counts is the height of the ground under both, not of the building. Higher targets are reached as on level ground, and hand-to-hand attacks don't change. The range outline shows the real area, bulging out over lower ground. `height_bonus` in an attack sets how much.
- **Cliffs stop direct shots** from below and above. Only what flies in a high arc, such as the shells of a Mortar or a Lobber, gets over them. **Buildings never stop a shot**, walls included: towers shoot over and through them, so a tower can stand behind other buildings or be closed in by walls.
- **Climbing tires.** Locals that fight hand to hand hit 12% less hard for every unit of height they climbed to what they attack, so 30% for each level of the map.

## The handbook
The game explains itself in a handbook of articles that link to each other, in a window over the game, in the way of Stellaris.

- **Every building, unit, local, technology, decree, mission, world and doctrine has an article**, with its numbers, what it needs, and what it leads to. More articles explain how to play, such as the maze, supplies and fire.
- **Every unit and local has a story** in its article: a few sentences about who they are and where they come from.
- **Links**: the name of anything else with an article is a link. Holding the cursor on one shows how that article begins, and Back and Forward work as in a browser.
- **F1 opens it at the right place**: at the button under the cursor, or else at what is being placed or selected. The ? button in the top bar does the same, and the menu and the sector have a button too.
- **It comes when it is needed**: the first time a kind of local, a fire or a shortage of supplies turns up in a run, a message says so, and F1 opens its article. First steps opens by itself the first time the game is started.
- Time stands still while it is open, and goes on afterwards if it did before.

## Main menu and debug mode
The game opens on a menu: continue the campaign, a new campaign, a saved game, a single run of Exploration or of Waves, debug mode, the handbook, settings, or exit to the desktop. A map number can be typed in for a single or a debug run. The Menu button during a run, and the end of a run, have a way back to it. The Menu button also exits straight to the desktop, which saves the run like leaving it does.

**Updates**: the downloaded game looks for a newer version each time it starts. If there is one, a note beside the menu says so. One click downloads it while the player goes on, and another button opens the page with what is new. When the download is done, the game installs it and starts again by itself if the menu is open; during a run it waits, and the menu then has a button for it. Without a connection nothing is said. The settings turn it off.

Debug mode is a normal run with extra buttons, for trying out defenses:
- **Emitters** are placed on the map and send out enemies at a steady rate, from one every two seconds to 20 a second. Clicking one removes it. Nothing comes out while a building stands on it.
- **Batches** of 10 to 5000 enemies set out at once, divided over the emitters. Without emitters they come from the local settlements of the next wave. Sent while paused, they wait until time goes on.
- **Building is instant**: buildings, upgrades, units and research are done as soon as they are ordered, also while paused, and no workers are needed. A button turns it off, for trying things at their normal speed.
- **Everything is free**: nothing is taken for what is built, upgraded, trained, researched, decreed or repaired. There is no upkeep, and supplies don't limit the units. Prices are still shown. A button turns it off.
- **All is unlocked**: nothing has to be researched, built or upgraded first. Research still has to be ordered for its bonuses, and levels of a building or unit still come one after the other. A button turns it off.
- **Fog of war** can be turned on and off.
- **Doctrines** are turned on and off one by one in a list, all of them off at first. Whatever already stands follows at once: walls grow or lose spikes, and towers and units shoot as they would with it. A saved run keeps them. Small modifiers are not in the list.
- **The waves are off** until they are turned on, and the timer stands still meanwhile.
- **The Town Hall can't fall**, and there is no victory, so a test can go on. All enemies can be cleared at once.
- The route preview shows the streams from the emitters.
- The map holds 5000 enemies at once.

## Saved games
A run can be saved at any time once the Town Hall has landed, and it goes on from there as it was: everybody is where they were, with the same orders, targets, health and work in progress.
- **F6 makes a quicksave and F7 loads it.** There is one.
- **F5, or the menu, opens all saved games**: save under a name, replace, load or delete one. The last quicksave and the last system save, which is one the game made by itself, stand side by side at the top. Below are the player's own saves and older system saves. The main menu and the screen at the end of a run have them too.
- **A run saves itself** every five minutes of play, and when the player leaves it or closes the game. The last three of each stay. The settings turn that off.
- **A loaded game is paused**, so that the player can look around first.
- **Before something is lost, the game asks**: what happened since the last save, when loading another game or exiting to the desktop without autosave, a game that is replaced or deleted, or a campaign that has gone on since.
- **Campaign**: the sector offers to go on with the expedition that is out. Loading an older game brings its campaign back to that moment, too. So a lost expedition can be tried again from a saved game.
- Shots in the air, bodies and what could be undone are gone after loading.

## The look
The game looks like a comic: light in hard steps, cool shade, strong colors and dark outlines around everything that stands on the ground. Buildings, units and locals are made of four materials that each take the light in their own way: brushed metal with dents, which mirrors where it is rubbed bright and along its edges, dark oiled wood, cloth that stirs in the wind, and clay for flesh, bone and stone, soft and full of thumb marks. The player's buildings are mostly metal. The ground itself is drawn in hard pixels. Smoke, fire and clouds are flat shapes with hard edges, and smoke stays see-through, so it doesn't hide the fight.

### The drone feed
The game can look as if a drone sent it by antenna to a television of the 1980s: tape with bleeding colors, snow, echoes and torn lines, on a tube with visible lines and dark, rounded corners. Bright things glow, what moves leaves a short afterimage, the picture is a little soft, and the tube has a bowed rim with a reflection. Towards the rim its thick glass warps the picture: shapes stretch and then get squeezed together, edges get red and blue fringes, colors drift and it gets a little less sharp. The middle stays straight. At first only the world looks like that, and not the interface. A readout, which can be turned off, shows whether it records or is paused, the time, and the heading and height of the camera.
- **Explosions upset the reception**, the more the bigger they are and the closer to the camera: for up to about a second lines tear and jump around the height where it went off, it snows, and colors turn and get lost. In a long barrage each does less.
- **The title of the main menu and the map of the sector are on it too**, with the same settings. The panels and buttons around them stay sharp.
- **F3 turns it on and off**, and its strength fades it in and out.
- It changes nothing about the game. Clicks land on what is seen under the cursor, also where the picture is bent. Over the interface only the colors warp and not the shapes, so that buttons stay where they seem to be.

## Sound
The player hears the battle through the microphone of the drone that films it. It has to carry the chaos of thousands and still say what is going on, so nobody in a crowd has a sound of their own.
- **Crowds**: locals who are close together are one sound, which grows from footsteps over a babble to a roar with how many they are, and gets louder when they fight. The march says whose they are: City-States have sandals, shields that knock softly and a drum, Kingdoms mail and hooves, and Industry boots in step and engines. A few of them are single steps and gear, and a column is a mass. At most four crowds are heard at once.
- **Shots, blows, deaths and explosions** share a limited number of places. The closest and heaviest go first, and what happens at the same moment in the same place becomes one heavier sound. A blow by hand is metal that clanks and gives way, different for claws, mauls, blades, pistons and rams. In a small fight each is heard as it lands, and in a large one they become one clatter. The blows of whoever is selected stand out from it, louder and with a deep end.
- **Everything sounds like what it is.** Each kind of gun has a sound of its own, made of what happens in it: the lock, the crack, the blast, the boom, the barrel that rings on, the recoil and the casing that falls. Each way to strike has one as well: a Stalker's claws, a Breaker's maul, a Strider's arm, spears, swords, clockwork and boilers. What is hit is heard as well: a shot goes into flesh with a wet squish and clanks on metal, over there where it lands and when it arrives. On the front line that goes deep into the body close by, squelches with a little echo further off, and is a thick slosh from far away. The dead sound like what they carried, such as a bronze shield that rolls away or a boiler that bursts.
- **Alerts** always get through, whatever the camera shows, and come from the side where it happens: something is under attack, the Town Hall is, a building falls, a unit is lost, a wave sets out, a fire breaks out. Each has a rhythm of its own, and all come out of a worn loudspeaker: they buzz, break up and cut out for a moment. Everything else gives way for a moment.
- **The microphone is tinny, and loses more the further out the camera is.** First the small sounds go, then shots, until masses, explosions and alerts are left in a narrow band. The drone itself is hardly heard: no rotors, and only a faint hiss from high up. But its antenna crackles, at no regular time, more from far away and while the battle is loud, and loud sounds break up a little.
- **The direct feed**: whatever is selected is heard from where it stands, clear and full, and clearly louder than the drone. It has depth: what is within five cells is right there, up to fourteen it is duller with a little echo, and up to forty-five the rest of the front rolls over as a low rumble. Guns and explosions have their whole weight there, with hard cracks and deep booms, while the drone only catches a tinny version of them. A building that stands still also has a quiet hum of its own, such as the motor of a tower. Units and locals have none while they stand, because a noise that goes on by itself is confusing. The rest of the battle is faint meanwhile. With several selected, it is the one that leads. It lasts as long as the selection.
- **Steps** are heard of whatever is selected while it walks, everybody for themselves: boots, claws, wet feet, thin metal legs or wheels. They are dull, so that many of them don't hiss. One worker taps along, and a whole army is a cacophony. The giants (the Behemoth, the Strider and buildings that walk) are always heard: a low motor hums and a metal foot comes down, in time with their walk. When three or more walk, only the feet are heard.
- **Water and fluids** are heard at every step, of all of the player's units and not only of those selected: water sloshes and drips, and pools of blood and goo squelch, suck and let go. Whoever is larger sloshes deeper, and going into the water makes a splash. Under water the step itself isn't heard, except that of giants.
- **Music** follows the fight: calm while nothing is going on, watchful with a bass and gears once a wave is on its way, and battle with drums and guitars while many are hit or die. It lies between the machines of the game and western guitars, isn't heard through the drone's microphone, and gives way to alerts. There are three pieces for runs and three for the menu and the campaign map. Each is played twice before another takes over, which never happens in the middle of a battle.
- **The menu and the campaign map** share a quieter piece, with the melody of the battle taken slowly. It fades out when a run begins.
- **The quartermaster** announces each technology that is done, "Heavy Loads is known.", and adds a line that fits it. A soft signal comes first, much quieter than an alert, and then the text appears letter by letter with a chittering. It has a volume of its own in the settings.
- **While the game is paused**, all but the alerts and the quartermaster is muffled.
- What the fog hides isn't heard.

## Settings
F10 or the menu open the settings, which pause the game. They take effect at once, and are kept for the next time.
- **Drone feed**: on or off, strength, interference (how bad the reception is), glow, afterimage, softness, glass, how much explosions upset it, how much the camera wobbles, the readout, and whether it lies over the interface or only over the world. The wobble is like that of a drone: the camera leans into each movement and swings for about a second where it stops. While the ground is dragged along it stays under the cursor. Big explosions shove it away and rattle it, the more the closer they are. Without the drone feed the camera is steady.
- **Microphone**: how tinny the battle sounds, how loud the crackle is, how often it snaps, how much more it does in a fight, how much loud sounds break up, and the hiss. While this page is open, single shots, blows and explosions are heard, to try it out.
- **Towers**: what new Gun Towers, Scatter Towers, Mortars and Gazers aim at. Towers that already stand, also in saved games, keep their target.
- **Interface size**: from 100% down to 60%, so that panels and letters take less of the window and more of the map shows.
- **Saving, updates, window and camera**: whether runs save themselves, whether the game looks for updates, full screen, whether the edges of the window move the camera, and how fast it moves.
- **Sound**: the volume, that of alerts, how much the drone's microphone does, and whether the direct feed is on.
- **Performance**: whether it shows what takes the time of every frame, and whether it writes that down for every run.

## Weather
Clouds, rain and wind move across the map. They decide how fire spreads (see "Fire"), and otherwise only change how the map looks.

- **Three maps**: how cloudy it is, how hard it rains, and where the wind blows. They reach past the edges of the terrain, so weather drifts in from outside.
- **The wind** slowly turns and changes strength. It carries the clouds and rain, turns aside for hills, and is stronger on high ground and in heavy rain.
- **Clouds** come in fronts, with clearer and stormier spells. They build up where wind blows uphill and over lakes, and thin out where it blows downhill.
- **Rain** falls from thick clouds and uses them up.
- **What the player sees**: cloud shadows drift over everything, rain falls where the map says so, slanted by the wind, and trees bend and sway, with gusts running through a forest. Outlines and markers are never dimmed.
- **The clouds themselves** come into view when the player zooms out past the height of the battle, until the whole map lies under them. Each one hangs right above its shadow and its rain, and those that rain are dark. Closer to the ground they are not drawn, because they would hide the battle.
- **The sky** shows when the camera looks across the map from low down, with the undersides of the same clouds. Mist lies around the map.
- Weather stands still while the game is paused. The same map number starts with the same weather.
- `resources/weather_data/standard.tres` can change all the settings, which `scripts/weather/weather_recipe.gd` lists.

## Planning and building
Building relative to other buildings only works if the player can see the rules, so what is shown must come from the same code that decides what happens.

- **What closes a gap**: most locals fit through any gap of one cell, and large ones need more (see "Room for the large ones" under "How enemies move"). Buildings that touch only at a corner are closed. Walls and towers close up there with a piece of wall, and between other buildings a thin wall post is drawn to show it.
- **The building area**: everything must be placed within 28 cells of the Town Hall, or within 18 cells of a finished **Pilgrim's Waystation**. That is measured from the middle of the building, and all of what is placed must be inside. A Pilgrim's Waystation needs Town Hall II and must be inside too, so the area grows outward step by step.
  - While planning, a blue line runs around the area. While placing, the ground outside is dark, on the minimap too, and what a Pilgrim's Waystation would add, or an unfinished one will, is tinted blue.
  - Locals go for a Pilgrim's Waystation like for other buildings. If it is lost, what was built around it stays and keeps working, but nothing new can be placed there.
  - Units and buildings that walk can go anywhere. An extraction building must stand inside, but its workers go to deposits outside.
- **What you see is what you build**: `BuildingPlacer.plan` lists the buildings the next click or drag will place. The preview draws it and placing builds it.
- **Walls are drawn as shapes.** While walls are being placed, the Defensive page also has:
  - **Line**: drag from end to end. It snaps to steps of 5 degrees and shows its angle, from 0 to 175. On the grid, a slanted line is a row of small steps. With Shift held it turns a corner along the grid instead.
  - **Circle**: click the center and then the edge, or drag from one to the other. With its center on a building, it goes evenly around that.
  - **Part of a circle**: the same, with the edge where the wall starts. Then go around, either way, and click where it ends. The rest of the circle shows as a guide.
  - **Edge first**: a button beside the circles swaps the first two clicks, so that the first sets the edge and the second the center. The circle then goes exactly through the first cell. The choice stays until it is changed.
  - Every shape is closed: each wall touches the next at a side or a corner. Where something is in the way it leaves a hole, and walls that are there already are kept and not paid again. Right click or Esc drops the shape. Placing walls always starts with the line.
- **Turning**: while a building is being placed, E turns it by a quarter with the clock and Q against it. Or click, hold and drag: the building stays where the button went down, its front turns to the cursor, and letting go places it. A right click or Esc before that gives it up. The next one starts the way the last one was left. A building that is wider than deep, such as the Barracks, takes up other cells when it is turned. Walls can't be turned, and an elevator turns by itself, with the cliff behind it.
- **The front**: while placing, the building itself shows where it would stand, with a white arrow and the word "Front" on the side that is its front. A selected building has the arrow too, unless it shoots or walks and so turns by itself. The flag of a building that trains starts out at its front, so units come out there until the flag is moved. A building that walked stays the way it went.
- **Distances**: while a wall or tower is being placed, blue tiles and a number show the free cells to the next wall or tower, built or not, in each of the four directions, up to 10. Other buildings show no distances, and none are shown to them.
- **Route preview**: while placing or paused, arrows show the streams the next wave will form, in a color per enemy type, as if the planned and unfinished buildings stood. It moves bodies by the same code as the enemies, so it can't disagree with them. If there is no way in, it marks the building they will break through.
- Sealing the map is allowed. Enemies then break through the weakest point.
- **Towers on walls**: a tower can be placed on a wall and becomes part of it, for its usual price. On a wall that stands it goes up without workers, and the wall keeps closing the way meanwhile. On an unfinished wall, workers build the tower instead. Undo takes the tower off again and leaves the wall.
- **Lowering walls**: after Kneeling Walls is researched at the Masons' Cloister, L lowers the selected walls into the ground and A raises them again, also while paused, when the route preview shows the ways as they will be. It is free.
  - **Lower All Adjacent (O) and Raise All Adjacent (E)** take every wall joined to the selected ones too, side by side or at a corner. Lowering goes on through walls that stand, and raising through lowered ones, so both stop at a gap, a tower or a wall in the other state. The tooltip shows how many walls that is. Raising them all counts as one time.
  - A lowered wall is open for everybody, locals too. It closes the way until it is all the way down (1.5 seconds), and again as soon as it starts to come up.
  - It waits to come up while a local, a unit on its way or a walking building is on it. Units that just stand there step aside.
  - Nobody attacks lowered walls, and nothing can be built on them. A tower in a wall can't be lowered.
  - **Gates have numbers.** Walls can be kept as groups like units, so with a gate under 1 and one under 2, 1 and A close the first, and 2 and L open the second. A wall can be in several groups, one for each scenario. If a wall of a group is lost, one that is built in its place belongs to the group again.
  - **Raising has a limit during a wave.** Once walls were raised while locals of a wave are on their way, no others can be for 15 seconds, then 30, then 60 and so on, until the wave is over or the next one starts. Walls raised within one second count as one time. Without this, a wave could be sent back and forth between two gates forever.
- **Undo**: Ctrl+Z takes back the last building, whole line or circle of walls or removal, also while paused, and Ctrl+Y (or Ctrl+Shift+Z) does it again. Undoing a placement gives the full cost back, as demolishing does. Undoing a removal costs what the removal returned. The building comes back as it was, damage and flag included, if it was removed less than 10 seconds of game time ago; after that, workers have to build it again. A training queue doesn't come back, because its cost was returned. Buildings the locals destroyed are skipped.
- **Build menu**: buildings are grouped as Civic (Town Hall, extraction, economy, and what extends the building area), Military (Barracks, Factory) and Defensive (walls and towers). `category` in a building's data file decides its page, with up to nine buildings each. One page is always open, and the tabs above it, or I, M and D, turn to the others. What is still locked has a padlock in place of its price. The ninth has the place of the Demolish button, which only shows while a building is selected. It is open while nothing is selected, and B opens it while workers are. A building's own letter works on every page. A click places one building, and with Shift held more can be placed. Towers and walls go on without Shift until the player stops with a right click or Esc, or picks something else (`is_repeated` in the data file).
- **Groups act together**: an upgrade goes to every selected building of the type that leads the selection, as far as the resources last, a unit is trained where the queue is shortest, and demolishing is undone in one step.

## What is on the screen
The interface is a computer of the 1980s: metal cases with green screens for what is read, and big brown keys for what is pressed. Icons, pictures on keys and what matters on the minimap keep their colors.

The map gets as much of the window as possible. It also shows in a narrow strip around the panels, which keep away from the edges. Only the top bar hangs from the upper one.
- **The top bar** has everything that counts at any time: resources, Pause as the largest key, the next wave with the health of the Town Hall below it and the button to call it, the number of units, locals and kills, policies, the handbook and the menu.
- **At the bottom** are the minimap on the left and the commands on the right. For units, Attack is a large round button and Stop a red one. The pages of the build menu are switches. What is selected or being placed shows beside the commands, and only while there is something.
- **Cancel and Back** are two buttons in two places that nothing else uses. Cancel, the red cross at the bottom right, calls off what is being placed or ordered, or takes back the last thing the selected building is making. It never leaves a menu. Back, the small arrow above the commands, goes to the previous menu, or lets go of the selection. It never calls anything off: what is being placed stays in hand, and training goes on.
- **Tooltips** are facts with icons: the price, what is still missing, health, damage, attacks per second, range, armor and speed, and in green and red which armor an attack is good or bad against. At most one short line comes below. The [handbook](#the-handbook) explains the rest, and F1 opens it at what the cursor is on.
- **On an ultrawide screen**, more than twice as wide as high, what is selected is in the middle instead, the commands stay on the right, and the minimap in its corner is larger. Panels and letters are only as large as on a screen with 1080 lines, so the rest goes to the map.
- **"HOSTILES INCOMING"** flashes across the view whenever a wave sets out, in red letters like those of the title.
- **The mission** is a small sheet at the top right, which F9 hides, together with the task over the map if there is one.
- **The menu** stops time and has saved games, settings, the handbook, another map or the way out, and a list of keys. Pausing with Space opens nothing, so that it doesn't get in the way of planning.

## Controls
The controls are those of Warcraft 3, with its default keys. **A letter presses the button that shows it**, so what it does depends on the selection.

| Like in Warcraft 3 | |
|---|---|
| Click, drag a box | Select: your units and walking buildings in the box, or else the other buildings, or else the locals |
| Shift | Adds to the selection or takes something out |
| Double click, Ctrl+click | Everything of that type in view. Every level of a building is a type of its own, and so is an unfinished one. Towers are only alike if all of their upgrades are at the same level, and walls if both are lowered or both stand |
| Ctrl+number, Shift+number, number | Keep the selection as a group, add to it, select it. Twice: look there. Works for units and buildings, walls too, and something can be in several groups |
| Tab, Shift+Tab | The next or previous type in a mixed selection. Its commands are the ones that show |
| Click an icon of the selection | Its type leads. If it leads already, only that one stays selected. With Shift, it is taken out |
| Right click | The usual order, on the map or the minimap: move, attack or work; the flag of buildings that train; the way of buildings that walk. It counts when the button is let go, for the spot where it went down |
| M, S, H, A, P | Move, Stop, Hold, Attack, Patrol; see "Orders" |
| Shift with an order | After the orders the unit already has |
| B, then a letter | Build: F Habitat (Farm), B Barracks, L Forestry Station (Lumber Mill), T Gun Tower (Scout Tower), S Laboratory (Blacksmith), Y Chapel of Trajectories, U Masons' Cloister, V Market (Arcane Vault), G Launch Pad (Gryphon Aviary), R Factory |
| Click, hold and drag while placing a building | Turns its front to the cursor and places it there when the button is let go |
| Q, E while placing a building | Turn it. For walls, these are the edge first and the circle |
| P, U, R, Y | Train a worker, upgrade, repair, rally point |
| Esc | One step: drops what is being placed or ordered, goes back to the previous menu, or lets go of the selection. It never takes back training, upgrades or research; only the Cancel button does. With nothing of that left, it opens the menu, and closes it again |
| F11 | Call the next wave early, in the mode Waves |
| F8 or the key left of 1, Backspace | The next idle worker, the Town Hall |
| Arrow keys, edges of the window | Move the camera |
| Wheel, Page Up, Page Down | Zoom; the wheel goes towards the cursor |
| Insert, Delete | Turn the camera. It stays turned, instead of springing back |
| Alt | Health bars over everything, and what is left in deposits |
| F9, F10 | Mission (quests); settings, in place of the menu, which pauses |

**One unit or walking building shows a tile for each of its stats**: damage, attacks a second, range, speed, armor, healing and so on, as they are now. Green is what upgrades and research add, red is what a shortage takes. Lamps behind the name of a unit show the upgrades of its type, and pointing at a tile, the lamps or the portrait explains them.

**What is selected shows as icons**, each with its health, if it is more than one thing. The type that leads has amber frames, and the portrait and the commands are for it. Small lamps show the upgrades of a tower, one column for each. From 17 things on, each type is one icon with a number. Buildings that go up show how far they are in gold.

| Only in this game | |
|---|---|
| Space, Pause | Pause. In Warcraft 3 Space goes to the last alert, which is Enter here |
| C, W, J, A, O, Z, K, H | Stone Cutter, Wall, Juggernaut, Scatter Tower, Mortar, Gazer, Pilgrim's Waystation, Elevator |
| Q, W | Train a Quarrier at the Stone Cutter, or a Woodcutter at the Forestry Station |
| T | Upgrade the trade of a Market |
| D, S, N, F | Upgrade the damage, speed, range or fire of towers |
| N, E, P | While placing walls: line, circle, part of a circle |
| Q | While drawing circles: begin at the edge or at the center |
| I, M, D | Civic, Military and Defensive page |
| T | Choose a tower's target; turn the line of a squad |
| D | Dig in with the selected units |
| W | Wardens raise or lower their shield wall |
| L, A | Lower and raise walls |
| O, E | Lower and raise walls with all that are joined to them |
| X, twice | Demolish |
| Ctrl+Z, Ctrl+Y | Undo, redo |
| Middle-drag | Turns and tilts the camera |
| Home, End | Tilt |
| Ctrl+middle-drag | Moves the camera |
| Right-drag | Moves the camera too |
| F1 | Handbook |
| F3 | The drone feed on or off |
| F4 | What takes how much of the time of every frame, on or off |
| F5 | Saved games |
| F6, F7 | Quicksave, and load it |
| F2 | Policies and orders. Its letters only work in its window |

- Other units, technologies and decrees use a letter of their name, as in Warcraft 3.
- Not taken over: the limit of 12 units in a selection, following a unit with a right click, and formations, apart from the line of a squad.

## Workers and construction
- The Town Hall trains workers, and a run starts with three. They can't fight, and locals attack them like any unit.
- **Placing a building pays for it and marks its site.** Free workers go there by themselves and build it, also when it was placed while paused. They spread out over the sites, nearest first, and several on one building add up.
- **A right click sends selected workers** to that spot, also while paused. If there is a site within 8 cells of it, they go straight to the closest one. Otherwise they walk there first and then take the closest work, wherever it is. The spot becomes the place where they wait, and sites near it come first.
- **A site is not there yet.** It reserves its ground, but it blocks nobody, can't be attacked and does nothing until it is finished. The route preview shows the locals' way as if every site were finished.
- **A site looks like a blue lattice** of the finished building, which fills from the ground up as workers build. Sparks show that somebody is working on it right now. Upgrades look the same.
- **Walls and towers go up much faster** than Civic and Military buildings, so that defenses can still be changed during a wave. `build_time` in a building's data file is the time one worker needs.
- Removing a site gives its full cost back.
- Workers need a way there, but can reach over one wall. They can shut themselves in or out.

## Gathering
- **A Stone Cutter comes with a Quarrier, and a Forestry Station with a Woodcutter.** More can be trained there. They can't fight, locals attack them like any unit, and they take up supplies.
- **They gather by themselves**: each goes to a deposit, works until it has a batch, and carries it to its node. Only what gets there counts. The load shows on their back.
- **The deposit nearest to their node comes first**, by the way they have to walk. Every cell has room for one, so the next one goes a little farther, as far as it takes. A node close to its deposit brings in more.
- **Gathering has three levels**, upgraded at each node for everybody who gathers for it. Level 1 is half as fast as level 3, and level 2 is in between. Level 2 needs Town Hall level 2, and level 3 any of the three ways to level 3 (Town Hall III, Citadel, Governor's Palace). The way there and back takes as long as before. The upgrade costs only money, and the node keeps working meanwhile. Several nodes are upgraded together, those furthest behind first.
- **While placing a node**, an outline shows the deposit that its first worker will go to, and the panel says about how much that brings in a minute. With a node selected, it does so for all its workers.
- **A right click on a deposit** sends selected gatherers there, and they go on around that spot until their next order. For Woodcutters, dense forest is the exception: they clear it.
- Walls can shut gatherers off from their node. They keep what they carry, and go on once there is a way.
- If a node is gone, its workers bring what they gather to the nearest other one. A new node takes in one of them instead of bringing another. Undo gives a node its workers back.
- `resources/unit_data/` has the size of a batch and the time it takes at level 1, and `resources/improvement_data/gathering.tres` the levels.

## Deposits
- **Every cell of rocks or trees holds an amount**, solid rock and dense forest the most. Each batch is taken out of it, and it shrinks as it empties. An empty cell is bare ground for good, so using up dense forest or solid rock opens a way, for locals too.
- **Something stays behind**: stumps where trees were, and small chips where rocks were, also after clearing or a fire. They hold nothing, stop nobody and can be built over.
- **What is left**: pointing at a deposit shows it for that cell and for the whole deposit. Holding Alt shows it for every deposit in view, and so does placing or selecting something that gathers it. Land that wasn't explored shows nothing. A selected node says how much is left within 18 cells.
- `resources/scenery/` has the amounts.

## Finds
Supply Pods, Fresh Carcasses and Wrecked Haulers lie around on the map. A unit that stays beside one for a few seconds takes all that it holds, once, and leaves scrap or bones behind.
- **What is worth more is guarded.** Pods and carcasses lie free in the wild. Wrecked Haulers lie in the territories of locals.
- A message says when one comes into sight. The minimap shows them in gold. Pointing at one tells what it holds, and so does holding Alt for all that were found.
- Nothing can be built on one before it is taken. `resources/scenery/` has the amounts, and the map data which there are and how many.

## Elevators
- **An Elevator stands at the foot of a cliff** and reaches the top, however high it is. A higher cliff means a longer ride. While placing it, the panel says why a spot doesn't work, and marks show the two cells where units get on and off. Those must stay free.
- **Units use it by themselves** whenever it is the shorter way, gatherers included. So one node can live off deposits on several levels. It takes up to 12 people at a time, or one wide unit.
- **Locals can't use it**, but they attack it like any building. If it is destroyed or removed, whoever is on it gets off at the nearer end.

## Clearing forest
- Woodcutters can also clear dense forest. That comes before gathering.
- **They only clear what the player points at**, because a forest can be part of the defenses. With the station selected, a right click on a dense forest puts its flag there, and woodcutters trained from then on clear the dense forest within 4.5 cells of it. Those that are out already go on with what they were doing, also when the flag moves on.
- **Woodcutters that are out are sent themselves.** A right click on a dense forest has the selected ones clear it within 4.5 cells. A right click anywhere else moves them there, and then they gather. That is also what they do when the forest is cleared.
- They start at the edges they can get to and work their way in. Several work on different cells side by side.
- Each cell takes one woodcutter 4 seconds and yields 2 timber, once. The trees are gone after that, for gathering too. `resources/scenery/dense_trees.tres` has the numbers.
- A cleared or used up cell is ordinary ground: units and enemies can cross it, and it can be built on. Loose trees are left standing. Enemies change their ways as soon as a new one is quicker, and the route preview shows it.

## What buildings can be told to do
Selecting a building puts its own actions in place of the build menu. They follow from its parts, so every building has the ones that make sense for it, and a group of the same type acts together.

| Building | Actions |
|---|---|
| Town Hall | Train workers, upgrade, government, repair |
| Barracks, Factory | Train units, upgrade types of units, repair |
| Stone Cutter, Forestry Station | Train gatherers, upgrade gathering, repair |
| Laboratory, Chapel of Trajectories, Masons' Cloister | Research, repair; the Chapel also upgrades types of units that shoot |
| Launch Pad | Send resources up or bring them down, once or again and again, and repair |
| Towers | Upgrade damage, speed or range, choose a target, repair |
| Walls | Lower and raise, alone or with all adjacent ones, once that is researched, and repair |
| Everything else | Repair |

- If there is more than fits, some buttons open a page of their own, and Back leads back.
- **Damage shows.** Buildings get soot, scratches and holes as they lose health, their lights go out, and from half of their health on they smoke (walls don't). Units and locals get wounds. Repairing or healing takes it away.
- **Repair** restores a damaged building bit by bit, for up to half of what it cost. It takes at least one worker beside the building, and more are faster. Free workers come by themselves; a right click on a damaged building sends the selected ones. It stops if resources run out.
- **Target**: a tower shoots at the nearest local, the toughest, the weakest, or the one closest to the Town Hall. Pick off medics and war machines with it. The settings say what new Gun Towers, Scatter Towers and Mortars start with.

## Towers
Four kinds, each bad at what another is good at. All are on the Defensive page and take one cell.

| Tower | Hits | Good against | Weak against |
|---|---|---|---|
| **Gun Tower** | one local, hard and slowly. The bullet goes on through those behind | single large ones, with Piercing also a single local in heavy armor | large crowds, and heavy armor without Piercing |
| **Scatter Tower** | everything close to its target, all of it only right in front of the tower | whatever comes right up to it, in any armor, and crowds at a gap | everything further away, armor most of all |
| **Mortar** (needs Siegecraft) | whom it lands on very hard, and those around them far less, over cliffs. Throws everybody around | armor far away, and breaking up crowds for other towers to kill | killing crowds, what is closer than its least range, and fast locals |
| **Gazer** (needs Rotary Barrels) | up to three locals at a time within 5 degrees, ten times a second for 2.4 seconds. Then it blinks for 1.6 seconds, to reload | large crowds in light armor | medium and heavy armor, and whoever comes while it blinks |

- **Damage, speed and range are separate upgrades**, three levels each. Every tower gets its own, in any order, and can have all of them. Several can be worked on at once, and the tower goes on shooting. Of several selected towers, the ones with the same upgrades take the next upgrade together, and Tab goes to the others. Choosing a target is for all of them. A single tower shows a tile for each of damage, shots a second, range and element: the number as it is now with research, how much that is over a new tower, lamps for the levels, and a bar for the one being worked on. **Each has to be researched first**, at a Chapel of Trajectories: Heavy Loads for damage, Quick Loaders for speed and Long Barrels for range. Ballistics then opens level III of all three. After that, every level is paid for at every tower. Level III of damage and speed together is about 2.5 times a new tower.
- **Each has its own shot**: the Gun Tower fires its barrels one after the other, the Scatter Tower a cone of pellets, and the Mortar a shell that can be seen flying. The shell follows its target, lands somewhere beside it and hurts only then. Lobbers work the same way, but don't miss. All other shots hit at once.
- **The player's units die in different ways**: they fall, swell up and burst, are torn to pieces by explosions and heavy blows, or burn. Giants stagger and come crashing down.
- **Units and towers count their own kills.** The number stands among the stats of what is selected, and for several it is the sum. A squad counts as one. Deaths by fire are nobody's, and local buildings don't count.
- **Locals die by what kills them.** Explosions tear them into charred pieces that trail smoke. Other weapons spin them, cut them in half, knock their heads off or send them flying, and fire makes them flail. Most fall away from the shot, and light troops burst.
- **Fights are wet.** Whoever is hit sprays, and whoever dies spurts, the larger the more. It flies, runs down walls and slopes, and gathers in pools that slowly dry. Walking through one splashes, and an explosion throws it up again. It changes nothing but the look, and while planning it fades to a stain.
- **Heavy troops and siege engines fall apart as they get hurt**: flags, shields, roofs, armor and wheels come off one by one until the crew shows, and what is left smokes and burns. So their health can be read off them. Machines blow up at the end, which hurts nobody.
- **One sees where their blows land.** They keep their weapon's length from what they attack, and a flash, sparks or pieces show the spot. The building shakes a little, and under a ram the camera does too.
- **Piercing** is a fourth upgrade for the Gun Tower, with one level, and needs Tungsten Cores. Its bullets then do piercing damage: far more to heavy armor, more to medium, and less to light.
- **Every tower can have one element**, chosen on a page of its own (E). Each has to be researched first, after Ballistics. Another one takes the place of the first at full price. What stands here is in `resources/elements/`:
  - **Fire** (Incendiaries): a hit has a chance of 20% to set fire to who and what is there. See "Fire".
  - **Cold** (Frost Cartridges): 25% slower for 2 seconds, on foot and in a fight. Those in heavy armor feel half. It doesn't add up.
  - **Lightning** (Leyden Jars): each shot sends one bolt from whom it hit to up to three others, each within 2.5 cells of the last. They take 20% of its damage, past armor. Everybody it touches has a chance of 20% to be stunned for 1 second, or 2 if made of metal, and is then safe for 6. Medium armor feels half of that, and heavy armor a quarter.
  - **Poison** (Tainted Loads): half of the damage of the hit once more over 4 seconds, past armor. Every hit adds to it. It doesn't work on machines.
- **A base uses one element with Town Hall II, and two with any of the three ways to level 3.** What towers have or are getting counts, not what is researched, and not the spikes of walls. Any number of towers can share one. If there is no room for another kind, its button is locked and says which are in use. "No element" (N, pressed twice) takes it out of the selected towers, and gives nothing back. Towers keep what they have if the Town Hall is lost.
- **Elements work together**, because each only knows its own effect. Locals show it: blue for cold, green for poison, flickering while stunned. None changes the way they take.
- **A Scatter Tower is for close up.** It does all of its damage up to 2 cells away, and less and less beyond, down to half at 5 cells, where its range ends. It also hits less and less there, see below. That is just past the least range of a Mortar. A second, fainter line on the ground shows where it does all of it. The range upgrade moves both lines out. Inside that line it also breaks armor: four times its damage to medium and five times to heavy armor, before the armor takes off its share. Its pellets run out in a crowd: whom it was aimed at takes all of the damage, and everybody else around them 15% less for each one hit before.
- **Towers can miss.** The chance to hit falls off evenly with the distance, up to the end of the range. The range upgrade stretches that too. The tile for the range and the handbook say how high it is.

  | | Up close | At the end of its range |
  |---|---|---|
  | Gun Tower | 97% | 92% |
  | Scatter Tower | 98% up to its inner line | 40% |
  | Gazer | 75% | 65% |
  | Mortar | lands anywhere within 2.5 cells of its target | the same |

  The Scatter Tower has that chance for everybody in its blast. A bullet of a Gun Tower or Gazer that misses hits somebody else within a cell of the target, if anybody is there. So misses count most against a few, and little in a crowd. Buildings of the locals are only missed by Mortars.
- More range doesn't change a Mortar's least range.
- **Every tower is weaker than a wall**, by where its role puts it, so towers need protection. Without research a wall has 4,000 health, a Scatter Tower 3,000, a Gun Tower 2,000, a Gazer 1,600 and a Mortar 1,000. A tower in a wall keeps its own health. On a damaged wall it starts with the same share of it.
- **A Gazer blinks when it has fired all of its rounds.** Several of them that see the same crowd at once also blink at once, so don't rely on them alone. If nobody was there for as long as it takes to reload, it is full again. Its bullets do only 20% of their damage to medium armor and 10% to heavy armor, and then the armor takes off its share. Each speed upgrade adds a minigun and fits more rounds into the same time. The blink stays as long.
- **A Gazer fires a narrow stream.** All bullets of a volley stay within a cone of 5 degrees around its target. If fewer than three locals are in it, the other bullets hit the same ones again. It chooses its target anew with each salvo, as the player set. During a salvo it goes on to whoever is closest to where it is aiming, so the stream swings through the crowd.
- **The eye of a Gazer shows what it does**: it turns to its target at once, and the steel housing follows late. The pupil gets wider with each minigun.
- **A Mortar's shell runs out.** Whoever it lands on takes all of its damage. Everybody else in the blast takes less the further out they are, down to 15% at the edge, and 45% less for everybody who was hit before them, from the middle outwards. A shell without upgrades does 200, so it is devastating where it lands: it kills the lightest local there and maybe one more, and takes a good part of the health of a thrower. A crowd it mostly throws apart, while other towers shoot at it.
- **A Gun Tower's bullet goes through.** It hits whom it was aimed at with all of its damage, and then everybody in line behind them, up to the end of its range, with half as much each time, for up to four in all. Whoever stands in front of its target isn't hit, and it stops in a building.
- **Upgrades show on the tower**, and what is added does the job: wider barrels with a mouth around them for damage, whose shots look bigger too, arms that load it for speed, one eye on a stalk per level and longer barrels for range, and a flame at the mouth of a Scatter Tower for fire. The Scatter Tower is a skull with its guns in its mouth, into which they jump back one after the other with every shot. Damage gives it meat and a pair of horns per level, speed an autoloader per level, and range only the eyes, the first of them out of its empty socket. The Gun Tower is a torso with a gun for a head, which gets one more barrel per level of speed, all in a row. They go off and jump back one after the other, and its fists punch along. Damage gives it sinew, a pair of horns per level and more elaborate barrels, and range an array of lenses on a stalk per level. The torso turns to its target at once, and the waist below it follows late. The Mortar is a torso without arms, with a barrel for a neck and its head thrown back, stapled together from the skins of several, and its flesh hangs over the edge of the base. With every shot a hoist lifts a round out of the base, the torso bends down, takes it between its ribs and swallows it upwards, until its nose sticks out of the split jaw. It leans forward for far targets and back for close ones. Damage gives it horns, sinew and heavier rounds, speed a bellows on each shoulder and then a heart, and range one more piece of neck per level, with an eye on it. Lightning arcs from the tower to whom it hits, and on from one to the next. Cold makes icicles and snow where it hits, and poison a cloud that hangs there. Locals beside spikes with an element show the same on a smaller scale.
- **A group** of the same kind is upgraded together. A click takes the ones that are furthest behind one level further. The lamps on the button show their level.
- The numbers are in `resources/building_data/` and `resources/improvement_data/`.

## Upgrades
- A building's data file can name its next levels, which are building types of their own with the same `id` and footprint. **If there are several, the player picks one of them**, and the others are out for that building. An upgrade costs resources and time but no workers, and the building keeps working meanwhile. Stopping it gives the full cost back.
- **The Town Hall** goes to II, which the Factory, the Pilgrim's Waystation, Musculature and the first element of towers need, and from there one of three ways, each with room for a second element:
  - **Town Hall III** brings in the most money, gets a second policy, and is needed for the great forms of the Juggernaut.
  - **The Citadel** has by far the most health, and shoots.
  - **The Governor's Palace** has room for the largest population and three policies.
- **Towers** have no levels. Damage, speed and range are upgraded one by one; see "Towers".
- **Units** are upgraded by type: those that shoot at a Chapel of Trajectories, and the others where they are trained. The Upgrades page (U) there has a path for each. A path goes step by step. The first needs nothing else, the second needs Ballistics for those that shoot and Grafting for the others, and the third, one of two, Symbiosis. It counts at once for all units of the type, wherever they are, and lasts for the run. Each building works on one at a time, and goes on training. Steel, bone and glands on the unit show what it has. The files are in `resources/unit_upgrades/`.
- No upgrade changes the footprint, so none changes the enemies' ways.
- Demolish, the button as well as the key, must be pressed twice, because it sits right below the upgrades. Ctrl+Z brings back what was removed.
- Demolishing gives back everything the building cost, its upgrades and one that is going on included. Undoing that brings back the same level.

## Research
Each discipline has a building of its own. It works out one technology at a time, for money and other resources, and several of a kind work side by side. Orders can be given while paused.

| Building | Technologies | Units that need it |
|---|---|---|
| Chapel of Trajectories | Heavy Loads, Quick Loaders and Long Barrels (damage, speed and range of towers), Siegecraft (Mortar), Rotary Barrels (Gazer, after Quick Loaders), Ballistics (level III of those, second upgrades of units that shoot), then Tungsten Cores (Piercing for Gun Towers), Rangefinding, and one for each element of towers: Incendiaries, Frost Cartridges, Leyden Jars and Tainted Loads. Also the upgrades of the Marksman, the Impaler and the Strider | Marksman, Impaler (with Ballistics) |
| Laboratory | Grafting (Breaker, Grinder, and the Revenant at a Factory; second upgrades of units that fight up close), Musculature (Strider, Juggernaut II; needs Town Hall II), Symbiosis (Siegebreaker, Living Bastion and Ravager, third upgrades of units; needs Town Hall III), Apotheosis (their last forms), and Quickening | Breaker, and all larger ones |
| Masons' Cloister | Masonry: Dressed Stone, Buttresses and Steel Core, one after the other, Kneeling Walls after the first (walls that can be lowered), and Counterweights (faster elevators). Settlement: Supply Lines (Launch Pad), then Prefabrication, Deep Extraction and Commerce | Strider |

- **Dressed Stone, Buttresses and Steel Core** make all walls and towers stronger, up to two and a half times.
- **Upgrades of towers are researched once and then bought at each tower.**
- **The tree is the same on every world**, so that it can be planned, and it starts over on every world, apart from the technologies that the faction has kept (see "Campaign"). Nothing else brings a technology or fighters along.

## Government
The Town Hall issues decrees, and higher levels bring more of them.

- **Policies** stay in force until they are taken back. Each gives something and takes something: Rationing, Martial Law, Forced Labor and Flesh Tithe. Each changes only a few percent at first. There is room for one, for two in Town Hall III and for three in the Governor's Palace.
- **Policies deepen**: every 3 minutes in force, what a policy gives grows a step, up to three times the first after 12 minutes. What it takes stays the same. Taking it back loses the steps, except if it is issued again before time goes on. The card shows the steps as lamps, what it gives now and at most, and when the next step comes.
- **Orders** happen at once and can be repeated after a while: Levy brings a little money and slows income for 90 seconds, and Militia calls eight Stalkers and four Marksmen to the flag at once, if the player can train both.
- **One window shows all of it**: F2, the Policies button in the top bar, or G at the Town Hall. Every policy and order is a card with what it gives in green, what it takes in red, what it costs, and whether it can be issued now. Above them are the places for policies, filled, free or still closed, with what opens them.
- **It shows what a choice would do.** The window adds up all bonuses, technologies and doctrines included, and pointing at a card shows what the click would change. It warns when that would leave too few supplies. Pointing at a total says where it comes from.
- Time stands still while the window is open. The names in amber open the handbook. The lamps on the Policies button show how many policies are in force, and how many there is room for.
- They only affect the world they are issued on. What lasts for the whole faction are doctrines, see "Campaign".

## Missions
What wins a run depends on its mission. The tracker at the top right shows how far along it is.

Every mission is played in one of two modes:
- **Waves**: everything is in view from the start, and waves come on a timer. They have many more light troops than in Exploration, right from the first, and the player can call the next one early.
- **Exploration**: the map lies in fog, and nothing comes until the player finds the first settlement. Destroying every building of the locals always wins it. Missions of a campaign can offer another way, such as shipping resources.

The goals:

- **Survive** a number of waves, of which the last is the final assault. A skirmish asks for eight.
- **Export** resources with a Launch Pad. Missions ask for so much that the rockets should go by themselves, see "Orbit" under the campaign.
- Where a mission doesn't end by itself, waves keep coming and growing, so that waiting doesn't pay.
- **Destroy** one or all local settlements. The tracker counts them, but doesn't say where they are.
- Losing the Town Hall loses the run in every mission.
- **The end of a mission shows stats**, won or lost: the time it took, the first contact, units trained and lost, locals killed, and for each settlement when it was found and destroyed. Paused time doesn't count.

## How enemies move
Enemies flow to the Town Hall like water down a drain. Every cell has a height, which is how long it takes to get to the Town Hall from there, and enemies run downhill.

- **There are no dead ends.** The flow goes around buildings and through gaps, and always leads on. Walls are only attacked where every way is closed, or too narrow for a large local.
- **Other buildings are targets too**, at a lower priority than the Town Hall. Locals go for one if the way to it is at least 30 cells shorter than the way to the Town Hall (`target_distance` in a building's data file), and go on once it is gone. So buildings outside a long maze, or along it, need protection. The route preview outlines what they attack first. Walls are never targets, and neither are towers that are part of a wall.
- **Weakest point**: in a closed base, the way in is the one that costs the least time, counting the full health of what stands in it. Damage doesn't change it, so the preview stays true during an attack. **Walls are stronger than any unit**, and than most buildings, so a gap closed by a unit gives way first unless it is a long way around. Towers are weaker than walls, so a tower in the wall of a closed base is where they break in.
- **Room for the large ones**: the size of a local says how wide a gap between buildings it needs. Everybody follows the quickest way that is wide enough, so one maze can lead the swarm and the war machines different ways.

  | Size | Gap |
  |---|---|
  | Small, small-medium | One cell |
  | Medium, medium-large | One cell, but it takes a gap of two if that isn't much further: each cell that is narrower counts as four more |
  | Large | Two cells or more |
  | Large-huge, huge | Three cells or more. No local is that large yet |

  Where no way is wide enough, a large one breaks what is quickest to clear, usually a wall beside a gap, until it fits. The route preview marks the place. Only buildings and units that close the way make a gap too narrow: between cliffs, trees and water everybody fits, or somebody large could be stuck for good. One that gets walled in where it is too narrow breaks out.
- **Momentum**: enemies take time to turn, so they swing wide around corners. Each type has its own.
- **Terrain**: climbing takes longer, and mire is slow to cross, so streams bend around both if that is quicker. Ramps push enemies downhill. Because buildings flatten the ground, they change this too. The player's units don't feel any of it. Each enemy type can feel terrain more or less.
- **Lanes**: every enemy keeps to a lane of its own and swings from side to side, so that a stream is several cells wide instead of a line. `spread` in an enemy's data file decides how wide. After running into something, it goes straight on for a second. The route preview shows seven of the lanes.
- **Seeds**: every run has a new seed, which bends the ways of each enemy type differently. The same seed and layout always give the same streams.
- **Waves come from the main halls of the local settlements**, which are outlined in red and shown on the minimap once they are known. The first two waves come from the one nearest to the Town Hall by foot, the next two from the nearest two and so on, and the final assault from all of them. Nothing can be built on a settlement. When some of its main halls are destroyed, waves get smaller by their share, and without any left, no more waves come.
- **Time to prepare**: 120 seconds before the first wave (in Exploration, counted from finding the first settlement), 240 before each of the next and 300 before the final assault, counted from when the last enemy of a wave has set out.
- **Calling a wave early**: in the mode Waves, the button with the red arrows beside the countdown, or F11, has the next wave set out at once. It is as large as it would have been, and the time before the one after it then runs in full. It works as soon as the last of the wave before has set out, so waves can overlap. The final assault asks first.
- **What is in a wave** follows from rules rather than a list. Every wave has a strength, measured in Gun Towers (see "Sizes"), that grows with its number and with the danger of the world. Each local takes up what its size is worth, and fire carriers and medics twice that. In Exploration the first is small if the player found the locals early, and from the second on they are hordes that keep the towers firing: about 300 locals, then 570, then 780 and more. In the mode Waves, more light troops come on top (`resources/game_modes/waves.tres`), which makes about 120 in the first, then 500, 900 and 1,200. They set out over 40 seconds. About a third of its strength is light troops, half in the Barrens, and by far the most numerous. The rest is divided over throwers and heavy troops, who are always there, and up to three other types, picked by the seed of the run: foot soldiers, shooters, fire carriers from the third wave on, raiders, pikemen and medics. The files in `resources/wave_data/` have the rules for each kind of world.
- **The large ones come step by step.** A few throwers are in every wave from the second on, and a few heavy troops from the third on, and both grow with the waves. War machines lead every fifth wave: one the first time, one more each time after that, and twice as many in the final assault. A giant comes with every tenth wave and with the final assault. What they don't take up of the wave goes to throwers and heavy troops around them. A wave that is stronger because the locals waited keeps to these numbers too.
- **Nobody turtles forever in a Purge.** From the sixth wave on, each wave is 15% stronger than the one before on top of its growth, and that adds up on itself: about twice as strong in the tenth, and seven times in the twentieth. None of it is light troops: it goes to throwers, heavy troops, war machines and giants. Each settlement that is destroyed takes three waves of that away again, besides making the waves smaller. The tracker says so when it begins. Numbers are in the mission's file (`presses`).
- **Crowds spill over.** If more of a wave comes to a gap than can get through, those who would have to wait take another way in, as long as that is quicker than waiting and at most half as long again. Small and fast locals take up less room. Who goes where depends on their lane and on how large the wave is, not on who happens to stand there, so the route preview shows it.

## The locals
Each world is home to one of three civilizations:

- **City-states**: bronze, blue tile, sunlight and clockwork. On the outer worlds of the campaign, and on some further in. They **hold together**: Spear Guards cover everybody close to them against direct shots, and the Sun Mirror burns one building from far away, hotter the longer it stays on it. Mortars and explosions go over the shields, and quick units can reach the mirror and distract it.
- **Kingdoms**: castles, plate armor and the first powder. On the worlds in between. They **charge**: a Knight that has gone straight on for eight cells is twice as fast, and its first blow does three times the damage and throws units. The Covered Ram shields whoever walks behind it. A way with many turns keeps them slow.
- **Industrial nations**: brick, steam and steel. On the worlds around The Cradle, and on The Cradle itself. They **shoot**: Fusiliers fire at what is beside their way, the Steam Tank shells buildings from afar and everything beside them, and Gas Carriers leave the ground burning. Their waves are a tenth smaller. Mortars reach further than they do, and armies can go out to meet them.

A run outside the campaign gets one by its map number. How a civilization fights, and what helps, shows on the campaign map and before landing. Their soldiers fill the same roles, and all of them drop organic material and something else, more for the larger ones.

| Role | City-states, kingdoms, industrial nations | What it does | Also drops |
|---|---|---|---|
| Light troops | Runner, Skirmisher, Scout | The swarm: small and fast, spread wide, and most of every wave. One takes two shots of a Gun Tower or three of a Scatter Tower without upgrades, and falls to the next, but bites weakly alone | Very little money, stone or timber |
| Foot soldiers | Spear Guard, Man-at-Arms, Fusilier | Tougher than light troops. Attack what closes their way | A little money, stone or timber |
| Throwers | Discus Thrower, Quarryman, Grenadier | Twice as broad as a foot soldier, medium armor, ten to a tower. Hurl something heavy at walls, towers and units beside their way, without stopping. They get through where light troops fall, so they show which side is too weak | Stone or money |
| Raiders | City Rider, Outrider, Dispatch Rider | On horses or a motorbike. As fast as light troops, ten to a tower. Out in the world they go for whoever shoots first | Money, or stone or timber |
| Pikemen | Long Spear, Halberdier, Lance Sapper | Slow, with something very long. The end of whatever is large and comes close | Money, or stone or timber |
| Heavy troops | Bronze Automaton, Knight, Steam Walker | Medium armor, five to a tower. Few blows, each of which throws whoever stands in front. Best met with Piercing bullets, explosions and spears | A lot of stone or money |
| Shooters | Archer, Crossbowman, Machine Gunner | Shoot at buildings and units beside their way, without stopping | Timber or money |
| Fire carriers | Oil Bearer, Powder Carter, Gas Carrier | Burst when they die or get to a building, and set fire to what burns | Money, or more organic material |
| Medics | Physician, Surgeon, Field Medic | Heal those around them | Money |
| Giants | Bronze Colossus, Procession Giant, Wrecking Crane | Worth five towers, and as tall as a house. Every blow shakes the ground, hurts everybody around where it lands and throws them. Comes in every tenth wave, and lives beside some settlements. Breakers, Impalers and Marksmen bring it down | A lot of everything |
| War machines | Sun Mirror, Covered Ram, Steam Tank | Lead the largest armies, are a match for a tower, break a wall alone, and a crew of light troops gets out when they are destroyed | Money, and a lot of stone or timber |

- None of them leaves its way for anything, so the route preview stays true for all of them.
- **They come in all sizes**: a light local comes up to the ankle of a giant, a war machine is more than five times as large as one, and no two in a crowd are quite the same. That is only for the eye.
- The mix differs by world: heavy troops in the Highlands, even more light troops in the Barrens, fire carriers in the Fenland.
- Up to 5000 can be on the map at once. If there are more in a wave, the rest sets out as soon as there is room.
- When a computer can't keep up with a fight, the game runs slower for a moment instead of standing still between pictures.

## Local buildings
A settlement is a group of buildings that can be destroyed. Units and towers shoot at one when no local is in reach.

| City-states, kingdoms, industrial nations | What it does |
|---|---|
| Assembly Hall, Castle, Arms Works: the main hall | Sends out the waves |
| Guard House, Gatehouse, Drill Hall | Sends out foot soldiers when the settlement is attacked, up to eight at a time |
| Lens Tower, Archer Tower, Machine Gun Post | Shoots at units in reach |
| Bath House, Infirmary, Field Hospital | Heals the locals and buildings around it |
| Courtyard House, Townhouse, Row House | Nothing, but it holds the most loot |

## Posts and their territories
Locals also hold posts out in the world, alone or in small groups. Those with heavy troops are at least 45 cells from the Town Hall, the others at least 20. They attack whoever enters their territory, and once killed they don't come back. While planning, an orange line runs around the territories that were seen. They are no part of the waves.

**They chase.** Once somebody enters the territory or hurts one of them, the whole group goes after the player, also beyond the territory. They follow whoever is within 16 cells, attack buildings on the way, and go back 12 seconds after they lost sight of everybody. So a fast unit can pull them to the towers, if it doesn't get too far ahead. Guards of settlements do the same. `pursuit_range` and `pursuit_time` in the enemy's data file set this.

## Fog of war
In Exploration, everything beyond what the player's buildings and units see is in fog.
- **Unexplored land** is fully hidden, on the minimap too. It lies in mist, and far away the mist turns into sky. Beyond the border of the map the mist is slightly darker, so the player can tell where the map ends. While the player picks the landing circle, a line shows the border too. The mist has no edge: it creeps well over explored land, least where the camera looks, and leaves units and buildings clear. When somebody explores more, it draws back. Only at the border of the map a little of it always stays. What showed around the landing zone before the landing counts as explored.
- **Explored land out of sight** is dimmed, but clearly visible: cliffs, lakes, forests and rocks. Locals only show where somebody sees them, and their buildings once they were found.
- **The first contact** is the moment a building or unit sees any part of a settlement. It is announced, marked on the minimap, and starts the countdown to the first wave, which comes from there. Until then the player may take as long as they want.
- **Waiting makes the waves stronger.** The first 5 minutes of a mission are free. After that, every 8 minutes until the first contact put all waves one wave ahead: found after 13 minutes, the first wave is what would have been the second, the second what would have been the third, and so on. Not in the tutorial.
- **It warns the others** within 5 minutes; the countdown shows in the box with the mission. Until then only settlements that the player has found send waves.
- **Beating it buys a minute.** If the main halls of the first settlement fall before the first wave, that wave comes 60 seconds later. It doesn't keep the player hidden: once no settlement they found can send anybody, all others know at once.
- **Once they are warned, waves come from more settlements**, also from ones that weren't found. The route preview only shows the streams of known ones, and says so if there are others.
- `SightAbility` sets how far something sees. Stalkers and Striders see furthest of the units.

## Fire
- **It starts** where a fire carrier bursts, or where a tower with fire hits. The tower never sets fire to a building itself.
- **It spreads** from cell to cell between trees, and would reach a building made of wood, but all of the player's are metal. How well something burns depends on its material. Rock, water, metal and bare soil never burn, so a strip of open ground or a row of stone walls holds it.
- **Wind drives it**, and strong wind carries sparks over a gap of one cell. **Rain** slows it down and puts it out.
- **Units and locals can catch fire themselves**, by standing in a fire or by being hit by something that starts fires: locals by the fire of towers, Lobbers and the Worldbreaker, and the player's units by fire carriers. In a squad, everybody burns on their own.
- **Whoever burns takes damage** for about 6 seconds, wherever they go, and armor doesn't help. It takes about half the health of a light local and leaves a Worker barely alive. Flames, a glow and smoke show who it is, and the panel says "On fire!". Rain puts them out sooner. They set nothing else on fire, and what is made of metal, such as a Strider, doesn't burn.
- **Everybody in a fire is hurt**, locals and the player's units alike. A burning building loses health, and goes out sooner while it is repaired.
- **Burnt trees are gone for good.** So a fire can open a dense forest that was part of the defenses, and the locals' ways change with it. Local settlements don't burn.
- Locals don't avoid fire, because the route preview couldn't predict that.

## Explosions
The shells of a Mortar, a Martyr and a fire carrier explode. That throws everybody around through the air, locals and the player's units alike.

- **Being thrown hurts nobody.** The explosion hurts whom it did before, within a smaller circle than it throws. Whoever it kills flies as well, and lies there for a moment.
- **Nobody gets past a wall or a cliff.** They bounce off, so everybody stays in the part of a maze they were in, and locals go on by the same way from where they land.
- **Weight counts.** Light troops fly furthest, heavy troops only slide a little, and war machines and Behemoths don't move. A sweep of a Behemoth or a Strider throws locals the same way.
- **A thrown local loses time**: it flies, lies there, gets up and starts again. For two seconds after that it can't be thrown, so Mortars can't hold a swarm in place forever.
- **A standing squad goes on closing the way** while its members are thrown, and they walk back into line.
- **The blow of a giant feels like one**: it shakes the view, upsets the reception and throws up pools the same way.
- The route preview doesn't show explosions, as it doesn't show fights.

## Sizes
Everybody who fights has a size, which says how much of a Gun Tower without upgrades they are worth. Health and damage follow from it, and prices grow with it.

| Size | Worth | The player's | The locals' |
|---|---|---|---|
| Small | 1/100 | | Light troops |
| Small to medium | 1/50 | Stalker, Marksman, Warden | Foot soldiers, shooters, fire carriers, medics |
| Medium | 1/10 | Breaker, Grinder | Throwers, raiders, pikemen |
| Medium to large | 1/5 | Revenant, Impaler, Juggernaut | Heavy troops |
| Large | 1 | Strider, Juggernaut II | War machines |
| Large to huge | 5 | Siegebreaker, Living Bastion, Ravager | Giants |
| Huge | 10 | Worldbreaker, Walking Citadel, Leviathan | |

This is about strength. How large their bodies are, in seven categories from Tiny to Behemoth, who is in which and what is missing: [size categories](docs/SIZE_CATEGORIES.md).

- **A job goes on top.** It says how long a group that is worth one tower takes to bring down a wall: from one minute, for those made to strike, to five, for those made to take hits, who are tougher for it. Those who hit many at once do half the damage.
- **Three light locals beat one Stalker or Marksman**, and two don't.
- **Everybody can damage a wall, but few can break one alone.** A single attacker only wears it down to a tenth of its health. As soon as a second one has hit it within four seconds, it can fall. Large to huge ones, and those made for sieges, break it alone: war machines, fire carriers and the Breaker.
- **Each size needs a step of its own**: nothing, then Grafting, the Factory with Town Hall II, Musculature, Symbiosis with Town Hall III, and Apotheosis. Of the last forms of the Juggernaut there can only be one at a time.

## Who beats whom
Units and locals are balanced against each other, and towers stand far above both. What counts most is whom the player sends against whom. Three kinds go around in a circle, and two have a job of their own:

| Kind | The player's | The locals' | Good against |
|---|---|---|---|
| Shock: fast, hits hard | Stalker, Revenant | Raiders | Shooters |
| Shooters: far reach, frail | Marksman, Impaler | Shooters, throwers, medics | The line |
| The line: tough, slow about it | Warden, Strider | Foot soldiers, pikemen, heavy troops, giants | Shock |
| Siege: made for something large | Breaker, Grinder | Fire carriers, war machines | The Breaker for war machines and giants, the Grinder for small crowds |
| Swarm | | Light troops | Whoever shoots, in numbers |

- **The table of fights** in `resources/combat/matches.csv` says for each unit and each local how a fight between equals ends, equal in Gun Towers' worth. A script fought all of them. It is for balancing: the game doesn't tell the player who beats whom.
- **It comes about through bonuses**: an attack does more or less damage to each kind (the `to_...` columns in `units.csv` and `natives.csv`), and to whoever is large, on top of armor. They count between units and locals only. Towers, walls and buildings neither have them nor feel them.
- **Fights last from a few seconds to over a minute**, by who meets whom.
- **Numbers still win.** Twice as many of the wrong kind can beat the right one, at twice the price.

## Armor and damage
There are six physical types of damage. Every armor takes a share off each, or adds to it.

| Damage | Who does it | Light | Medium | Heavy | Buildings |
|---|---|---|---|---|---|
| Generic ballistic | Bullets, scatter shot, arrows | 25% more | 25% less | 50% less | 50% less |
| Piercing ballistic | A Gun Tower with Piercing | 25% less | 25% more | 50% more | 25% less |
| Explosive | Mortars, shells, powder | the same | 25% more | the same | 50% more |
| Slash | Blades, claws | 25% more | 25% less | 50% less | 50% less |
| Pierce | Spears | 25% less | 50% more | the same | 50% less |
| Crush | Mauls, fists, feet | 25% less | the same | 25% more | 25% more |

- **A type can differ from its armor.** Marksmen stop half of every bullet and take half as much again from blades. Breakers are the other way around, and weak against spears.
- **A weapon with two types** does half of its damage in each, such as a Knight with hooves and lance. Slash and pierce never go together, and crush can go with either.
- **Fire is not one of them**, and no armor helps against it.
- **Giants are barriers for each other in a fight.** Units wider than a cell, such as Behemoths, Striders, Lobbers and Impalers, don't stack up while one of them fights, holds its position or is dug in. The others go around, or wait behind. On their way they get through each other and through parked ones, and spread out where there is room. Everybody else always passes their feet.
- **Nobody is given a place it can't get to.** Beside mire, an Impaler gets a place on dry ground.
- **The kind of armor also says how firmly somebody stands.** Light bodies slip past others and hold nobody up. But where they stand, each has a spot of its own, a cell wide. Whoever finds it taken goes to the nearest spot from where it can hit its enemy, or waits behind. **If a larger unit holds that enemy, light ones on an attack-move or patrol don't wait:** they stream past its feet, on to where they were sent. Locals who shoot at a larger unit keep doing so while light ones run past. Those of the player who walk the same way stay apart too. Locals do the same where they fight, except for the light troops of a wave: they swarm, four to a cell. Those behind press on against a building, or wait their turn at a unit. On their way, locals pass through each other. None of that changes the way of a wave. Medium ones hold their ground, close one cell and occupy four locals. Heavy ones close two by two cells and occupy twelve, so crowds go around them. Lighter units make room for heavier ones, and not the other way around.

## Training and units
- **Towers and units have different jobs.** One Gun Tower is worth fifty Stalkers or one Strider. Units take their time, so they are for excursions between the waves and for holding a gap, and only towers stop a large wave.
- A building trains the units listed in the `TrainAbility` in its data file; the units themselves are in `resources/unit_data/`.
- Up to 12 units wait in the queue of a Barracks or Factory, and five in that of any other building (`queue_size` of the `TrainAbility`), the one in training included. They are paid for when ordered, also while paused, and taking one out or demolishing the building gives the full cost back. If locals destroy the building, its queue is lost.
- **Flag**: a building's units gather around its flag and guard that spot. Moving the flag only counts for units trained after that. Those that are out already stay where they are.
- **Guarding**: units go after locals that come near their post, but not by a long way around walls, and then walk back. Units obey the same walls and gaps as locals. A Breaker leaves the cell it closes to do so, and Hold keeps it there. Strider and squads stay where they are.
- **Striking back**: a unit that is attacked while it has nothing to fight goes after its attacker, Strider and squads too, and opens the way it closed until it is back. It gives up 5 seconds after that one's last hit, or if there is only a long way around. On a Move it goes on, and with Hold or dug in it stays.
- **Locals of a wave attack units that close the way** before they go around. Each such unit holds a few at a time (4 for a Breaker, 12 for a Strider), from up to 16 cells away. The others follow the path around it, which is what the route preview shows, and once one falls, the next comes. Units that don't close the way draw two at a time (`draws`), Workers included. Whoever touches a unit fights it.
- **Every local can attack every unit and building.** Once its target is dead, out of reach, or behind walls or cliffs, it takes the nearest one that it can get to. If walls shut everybody in, it goes for the walls. Locals can't use elevators, so a ride shakes them off.
- **Small units don't close the way** and are cheap enough to be sent ahead through the territories and lost. Larger ones do, and are an investment.
- **The Barracks** trains Stalkers, Marksmen, Wardens, Breakers and Grinders and can be built from the start. **The Factory** needs Town Hall II. It trains Revenants, Impalers and Striders, and Juggernauts can be built once it stands.
- **The abominations** are people of the cult, rebuilt with the organic material, pneumatics and chrome:

| Building | Unit | What it is for |
|---|---|---|
| Barracks | Marksman | Has a gun for a head. Stands alone behind the line and shoots far. Frail. Needs no research |
| | Warden | A foot soldier with a sword and a shield grown onto its arms. Slashes, and forms a shield wall with others: see "Shield wall". Needs no research, but some timber |
| | Grinder | Blasts ground bones at everybody right in front of it. For small crowds of weak locals, and poor against anything large. Needs Grafting |
| | Breaker | Holds its ground. Its maul sweeps those in front of it and wrecks the locals' buildings. Needs Grafting |
| | Stalker | Stands alone. The cheapest and fastest, sees far, for exploring. The base unit: it costs only money, so it can be trained before any local was killed |
| Factory | Revenant | Fast, for hunting whoever shoots, and heals from what it kills. Spears stop it. Needs Grafting |
| | Impaler | Half a crossbow on a cart. Drives a spike through one strong local at a time, from further away than they can answer. Slow, and riders reach it. Needs Ballistics and a Chapel of Trajectories |
| | Strider | A walker that climbs cliffs. Shoots, and sweeps what comes close. Needs Musculature |

**Eight units are set aside** until each has a job among the sizes: Mauler, Bulwark, Spitter, Lobber, Lure, Mender, Martyr and Behemoth. They can't be trained and aren't in the handbook, but their files are kept, and saved games with them work. What this file says about squads, vehicles and the Behemoth is about them.

### Upgrades of units
Every type has three steps. The third needs Symbiosis and is a choice: only one of the two can be made in a run.

| Unit | 1 | 2 | 3, one of two |
|---|---|---|---|
| Stalker | Speed | Sight | Pack: stronger beside other Stalkers. Ghost: locals notice it late |
| Marksman | Range | Attack speed | Piercer: shots go on through the line. Marker: the target takes more damage from all |
| Breaker | Armor | Damage | Wrecker: more damage to the locals' buildings. Giant Killer: stuns large locals |
| Warden | Armor | Damage | Barbed Rims: whoever hits it is hurt. Locked Shields: far more armor in a shield wall |
| Grinder | Attack speed | Range | Wide Mouth: a wider blast. Slurry: slows whoever is hit |
| Lure | Health | A louder call | Decoy: leaves a double behind when hit. Sting: slows locals around it |
| Revenant | Heals more | Attack speed | Undying: gets up again once. Terror: small locals run away |
| Bulwark | Health | Spikes hurt attackers | Anchor: armor while it closes the way. Wide Stance: closes six cells |
| Mauler | Damage | Armor | Frenzy: faster the more it is hurt. Wall of Flesh: health |
| Spitter | Damage | Range | Acid: eats armor away. Volley: hits two at once |
| Lobber | Splash | Attack speed | Fire Shells: set fires. Tar: slows |
| Impaler | Damage | Range | Skewer: hits everybody in a line. Harpoon: drags the target closer |
| Strider | Speed | Damage | Climber: climbs two levels. Stomp: throws locals when it comes off a cliff |
| Mender | Heals more | Healing range | Field Surgeon: brings back the fallen faster. Growth: heals buildings too |
| Martyr | A larger burst | Speed | Seeds: leaves smaller bursts. Shock: throws further |
| Behemoth | Damage | Armor | Quake: sweeps all around. Devourer: heals from kills |

Nothing makes a unit as tough as a wall: 95% of one is the most.

## Ways to move
| Way | Who | Mire | Cliffs | Water | Dense forest | Needs a gap of |
|---|---|---|---|---|---|---|
| On foot | Squads, Stalkers, all workers | 75% speed | No | Up to 2 deep, at 80% speed | No | 1 cell |
| Wheels | Lobber, Impaler, Mender, Martyr | No | No, and 75% speed on ramps | Up to 2 deep, at 80% speed | No | 2 cells |
| Legs | Strider | Yes | Climbs one level at 59% speed, without fighting | Up to 2 deep, at 80% speed | No | 2 cells |
| Giant | Behemoth | Yes | No | Up to 2 deep, at 80% speed | Tramples a way at 65% speed that stays open for everybody | 3 cells |

- **Water gets one deeper with every cell from the shore.** While planning, a pale line follows the exact shore, and a blue line runs around the darker water that is more than 2 deep. All units wade through the water between the two, but locals never follow. Those on foot do it when it is quicker than going around. They sink in and can fight there, but don't stay: whoever is sent somewhere or stopped ends on the shore.
- **Wading shows**: rings spread from every step and add up to a wake, and drops fly up. Larger units stir up more.
- Units that are sent together take a way that all of them can take, if there is one.
- If somebody can't get all the way, a message says so and what stops them.

## Shield wall
Wardens slip past others like any small unit. With Shield wall (W) they line up shoulder to shoulder across the way of the locals, in the middle of where they are, and raise their shields.

- **Each closes the cell it stands on**, so a line of them closes a gap, and the outline and the route preview show it beforehand, also while paused. Up to 12 stand in the first rank, and more make a second one behind it.
- **In the wall they take 35% less damage**, stab over the rim of their shields, and never leave their place by themselves. Three locals at a time fight each of them, and the others go around if there is a way.
- **They walk at half speed** with their shields up, and line up again where they are sent.
- **W again lowers the shields.** They step apart, and the way is open.
- A wall of stone is still far stronger: a shield wall is for the minute until there is one, and for armies away from home.

## Sweeps
A Behemoth, and a Strider up close, hit everything in an arc in front of them. The arc shows on the ground while they wind up, so locals that leave it in time aren't hit. Whoever is hit is thrown, heavy locals less far.

**The blast of a Grinder** is a sweep too, but reaches further and comes without a warning on the ground. It fills up for 0.9 seconds, which is seen by its swelling throat and heard as whirring and churning, turns with its target meanwhile, and then lets go of all of it. It hits everybody in front of it at once, hardest right at its mouth and less the further away they are, like a Scatter Tower.

## Squads
Units are obstacles that walk, so that the player can rebuild the enemies' way at any time. A squad is one unit with several members.

- **A standing squad closes the cells under it**, like a wall. The enemies' way changes as it does for a building: a few attack it (see "Training and units"), the rest go around, and only break through where every way is closed and the squad is the weakest point.
- **It opens the way as soon as it walks**, in a column that fits through a gap of one cell. Where it arrives it lines up and closes the way at once if it was sent there, and after two seconds if it was only guarding or chasing.
- **The line** stands across the way locals take at that spot, shrinks to fit a gap, and snaps to walls next to it. Several squads sent to one spot continue each other's line, or stand behind it where it is full. Turn (T) turns the line by a quarter.
- **Planning works while paused.** An outline shows the cells a squad will close, and the route preview shows the locals' way as if it had arrived.
- **Your own units walk past a standing squad**, and buildings can be put where one stands. It then moves aside.
- **Members fall one by one** as the squad loses health, and hit for themselves, so a hurt squad hits less. It keeps its line until the last one falls. A Mender brings members back.
- **Vehicles and giants** close the way in the same manner, with a square of two by two or three by three cells. Turn does nothing for them.
- Stalkers stand alone and never close the way.

## Armies
An army is whatever is selected, or kept under a number. Units that are ordered to move, attack a spot, patrol or dig in together walk at the pace of the slowest, once they are in their order. Before a passage of one or two cells they line up, and go through one after the other in that order.

- **Walking buildings can be part of an army**, such as the Juggernaut. Units don't mix with other buildings. It gets Move, Attack, Stop and Hold along with the units, and stands behind them. With Attack it stops on the way while it can shoot at something. It doesn't patrol or dig in. Tab goes to its own actions.
- **They stop on the side of the walls they were sent to.** If it gets tight, they stand closer together, and only go through a gap or around a wall once there is no room left. A click on a wall means the side that is closer to the cursor.
- **They stay together on the way**: those who are ahead slow down, and those who have fallen behind hurry. Nobody waits for units that are very far behind. Close to an enemy, everybody fights.
- **After a turn, those who belong in front pass the others.** They go as fast as they can until they are as far ahead as usual, and pick the widest gap. Those in their way slow down and step aside, as far as walls and cliffs allow. So Maulers get past Spitters when an army turns around.
- **They arrange themselves** when they are sent somewhere together. From the front to the back: those with shields (Wardens), lines and squares that fight hand to hand, single units that do, those that blast at close range (Grinders), lines and squares that shoot, single units that do, and those that can't fight. The front looks towards the locals' route after a Move, and ahead after an Attack or a Patrol. They keep that order on the way. A single type stands as before.
- **Those that can't fight** come along behind when the others are sent to attack a spot, except for workers and gatherers.
- **Dig in** turns an army into a ring that is closed all around. It takes at least one squad that can close the way. Workers, woodcutters and quarriers can't dig in.
- **The ring** is as wide as the lines and squares of its squads allow. Those who fight hand to hand stand in it, the strongest towards the locals, and the others inside. If there are too few, some who shoot help out, or everybody spreads thinner. Cliffs, lakes, rocks and buildings are part of the ring, so an army closes less ground beside them.
- **Before the click** the outline shows every place, and the route preview what the locals will do about it, also without pausing.
- **Digging in takes 10 seconds** from when a unit is in its place. Then it takes 60% of the damage, and its shots reach 20% further. It still never lasts longer than a wall, so upgraded walls also help armies.
- **Any other order ends it.** Packing up takes 5 seconds, or less if it wasn't done digging. The ring stays closed for that long.
- **Locals go for it** like for a building: if the way there is at least 30 cells shorter than the way to the Town Hall. So it draws a swarm away from the settlement. An army on its way, or one that only stands, is no target.
- A click on one of them selects the whole army. When a squad in the ring falls, its part is open. A building put in the ring closes its cell.

## Orders
Selected units show their orders in place of the build menu. They work while paused, and go to every selected unit that can follow them.

| Order | Key | What it does |
|---|---|---|
| Move | M | Then click a spot. Units don't stop to fight until they get there. Workers, woodcutters and quarriers take the closest work there |
| Stop | S | Drop everything and guard this spot |
| Hold | H | Stay exactly here, and fight only what is within reach |
| Attack | A | Then click a local to go after it until it is dead, or a spot to go there and fight whatever comes near on the way |
| Patrol | P | Then click a spot. Units go back and forth between here and there, and fight whatever comes near |
| Turn | T | Squads only: turns the line by a quarter |
| Shield wall | W | Wardens only: raise the shields and close the way in a line, or lower them if all have them up; see "Shield wall" |
| Dig in | D | Then click a spot. The army goes there and forms a closed ring; see "Armies" |

- **A right click** is Move, or Attack if it is on a local and any selected unit can fight. Units that can't fight then stay as they are.
- **With Shift held**, Move, Attack and Patrol wait until a unit has done what it was told before. A worker finishes a building first. Any order without Shift drops those that wait.
- After Attack, Move and Stop, units guard the spot where they ended up, or hold it if they are in a shield wall. Hold and Patrol last until the next order.
- Workers, woodcutters and quarriers told to stop or hold take no work until their next order.
- Esc or a right click calls off an order that waits for a click.
- **Build**: with workers selected, B opens the build menu.

## Abilities
- What a building or unit can do is a list of parts in its data file, such as attack, move, build, gather, income, extract, supplies, upkeep, train, armor, healing, stomping, sight, elevator and territory (which lets the player build around it). A wall only has lowering. Any building can have any mix of them, and buildings, units and enemies use the same attack.
- Enemies have the move and attack parts. Local buildings can also send out waves (send) or guards (guard). What is scattered over the map has parts too: rocks and trees can be gathered from, solid outcrops and dense trees also block the way, and dense trees can be felled.
- **Everything counts as one material**: metal, wood, cloth, flesh, rock, soil or water. For buildings, units and locals, that is what one sees most of. Whoever is alive is flesh, whatever they wear, and a building never is. How a thing burns and what it sounds like when it is hit follow from it.
- The move part makes a building walk. It is not meant for the Town Hall.

## Walking buildings
- With a walking building selected, a right click sends it there, also while paused. Its destination is outlined, and the route preview shows the locals' way as if it had arrived.
- **On its way it is off the grid.** The gap it leaves opens at once, and it blocks nobody. It keeps shooting. Nothing can be built on top of it.
- **It needs room for its whole footprint.** A building of two by two can't get through a gap of one. If it can't reach the spot, it goes as close as it can, and it finds a new way when buildings change.
- **On arrival it is an obstacle again**, lined up with the grid. If something was built there meanwhile, it takes the nearest spot it can reach.
- Locals fight a walking building that comes within arm's reach, like a unit. Once it stands they only attack it if it closes their way, like any building.
- While walking it still earns income, but it collects nothing from deposits and no trained units come out.
- There is one so far: the Juggernaut, a slow gun platform of two by two that can serve as a gate. It stands up to walk and sits down to close a gap.

### The Juggernaut
It starts as a clean piece of Town Hall on legs. Flesh and bone take it over with the second level, and from there it grows in one of three directions, which rules out the other two. It can be upgraded while it walks and fights.

| Level | Needs | What it is |
|---|---|---|
| Juggernaut II | Musculature | More health and damage, and it stomps |
| Siegebreaker | Symbiosis, Town Hall III | One huge gun, whose shells hurt and throw a group |
| Worldbreaker | Apotheosis | The longest range and hardest hit of all. Sets fire to forests |
| Living Bastion | Symbiosis, Town Hall III | The toughest of the three. Heals buildings and units around it, and the player can build around it |
| Walking Citadel | Apotheosis | The same, but far stronger |
| Ravager | Symbiosis, Town Hall III | A fast beast with six legs that tramples the swarm |
| Leviathan | Apotheosis | Faster than most locals. Its stomps kill and throw whole groups |

- **It stomps** when locals come close, which hurts all of them around it and throws them. The player's own units stay on their feet.
- **There can only be one last form at a time**, one that is still being worked on included.
- Healing is free, and works on walls and towers too.

## Campaign
Between runs the player looks at a sector of thirteen worlds: four rings of three, and the Cradle in the middle, where the locals come from. A campaign lasts five expeditions at least, so it is a run of its own rather than an endless one, and it is saved after every step. There is one campaign at a time. **New campaign** in the menu replaces it for good, and asks first if an expedition was already sent and the campaign isn't over.

- **Difficulty**: Easy, Normal or Hard, picked for the whole campaign when it begins. It only changes how many locals there are: in waves, uprisings, groups out in the world and among the guards of settlements. Normal has 70% of those on Hard, and Easy 45%. The side panel of the sector names it, and the strength shown for each world includes it.
- **Expeditions**: the player picks a world next to one that is held, or in the outer ring, and up to 150 of each resource from the stockpile to take along. Every world shows its kind, its mission, its danger and what it yields before that. Each ring further in is more dangerous: the locals are stronger and have more settlements, from one or two in the outer ring to five on The Cradle. Every expedition makes the whole sector a little more dangerous.
- **The screen is made for comparing worlds**: what each brings in and pays shows as icons, and the strength of its locals as a bar, and on the map for worlds in reach. Cargo stays in sight above the button to launch, with a warning if going there means losing another world. Pointing at a doctrine or infrastructure shows what it does.
- **New worlds are explored**: in fog, with one of these missions: Purge (drive the locals out), Harvest, Quarry (destroy a settlement and ship timber or stone) or Flesh Trade (ship organic material). The Cradle can only be won by destroying every settlement, which wins any of the others too.
- **Kinds of world**: Verdant, Highlands, Fenland and Barrens differ in their land, weather, locals and missions. Worlds in the outer ring belong to city-states, The Cradle to industrial nations, and each ring between has all three civilizations.
- **The first harvest of a world is brutal and exhausting, and then it trickles.** A mission ships thousands of a resource, against large swarms. The outer ring asks for a quarter of that, and each ring further in for a quarter more. Once the world is subjugated, it only brings in a little every cycle.
- **A captured world** yields resources to the stockpile after every expedition, and has room for one piece of infrastructure: an Orbital Dock, Refinery, Gene Archive or Garrison. They also cost 300 to 800 money, which is more than one mission pays, so some has to be sent up. Most of these cost over a thousand of another resource, so a world deep in the sector whose mission is to ship resources pays for one to three of them, and one in the outer ring for a Refinery at most.
- **Doctrines**: after each capture, the player picks one of three, for the rest of the campaign. Each is a strange rule about a tower, the walls, a unit or money, and can only be had once, so that every campaign ends up with a build of its own. There are 28, and what is offered is chance. A few examples, by school:
  - Ordnance: Gun Towers on the same run of wall fire faster for each other. A Scatter Tower that has not fired for 2 seconds does triple damage.
  - Masonry: walls grow spikes. Locals in a gap one cell wide take more damage. Habitats become part of the wall.
  - Flesh: whoever a Stalker hits takes more damage from everything. A Breaker grows with every building it brings down.
  - Ledger: locals stop at Markets. The money one holds pays interest.
- **Spikes with an element** come from three of them, stack, and grow on all walls by themselves: Frost on the Nails (15% slower beside a wall, and for 2 seconds after), The Live Fence (whoever strikes the wall is stunned for a second, whoever is beside it has a chance of 10% per second, and it jumps on to two others for 5 damage) and Bitter Thorns (1.5 damage a second to the living beside it, and for 3 seconds after, past armor).
- **Synergies of elements** are four more. They need towers or spikes with those elements, so level 3 of the Town Hall if both are on towers, and make a local that suffers from one react to the other:
  - Spark and Tallow (fire and lightning): a burning local that lightning stuns explodes, for 60 damage to itself and all locals within 1.6 cells. Its fire is out, and nobody else is set alight. It doesn't hurt the player's own.
  - Foul Incense (poison and fire): a poisoned local that catches fire gives its poison off as a cloud. The living within 2 cells lose 8 health a second for 4 seconds, past armor. Clouds don't add up.
  - The Long Handshake (cold and lightning): a bolt jumps on to slowed locals without using up its jumps, up to 6 times.
  - Breaking Bread (cold and explosions): a slowed local killed by an explosion shatters, for 25 damage to all locals within 1.5 cells. The explosion of Spark and Tallow counts, but pieces never shatter the next one.
  - Whatever slows counts, tar as well as cold. Metal doesn't burn, and machines can't be poisoned.
- **Small modifiers** come with each doctrine: two in the outer ring, up to four at the Cradle, such as Gun Towers that do 6% more damage to heavy armor. The same one can come up to three times and adds up. After a defended uprising the player picks one out of three.
- **What a doctrine does shows where it counts**: a building or unit that one touches has a tile or a line for it, with what it comes to right now, such as how much faster this very tower fires. The Policies window and the sector list what the faction has, and pointing at one shows its rule.
- **Kept technologies**: after every expedition that is won, a defended uprising included, the player keeps one technology that was researched on it. Every later expedition of the campaign knows it from the start. It can only be one whose requirements are all kept already, so the tree is climbed in its order here too. One that needs a level of the Town Hall waits for that level on every world. Upgrades of units can't be kept, and a new campaign starts with none.
- **Orbit**: the Launch Pad sends resources from a world up to the stockpile and brings them down. It can also keep sending and keep bringing down: every resource that is switched on takes its turn, again and again until it is switched off, and what there isn't enough of is passed over until there is. On one pad a resource only goes one way, so switching it on in one direction switches off the other. What is brought down is taken off what a mission counts as sent, and the tooltip says so. What was sent up is safe, even if the world is lost. That is also how a skirmish can save up for an emergency.
- **Uprisings**: after an expedition, the locals of a held world may rise up. The next expedition can defend it, with the whole map in view and 7 or 10 waves to hold out, for a reward. If the player goes elsewhere or fails, the world and its infrastructure are lost, but no charter. It can be captured again.
- **Losing**: a lost expedition to a new world costs what was taken along and one of three charters. One that was left can be gone on with where it was saved, or started over as it was sent. Without charters the campaign is over. Taking the Cradle wins it.
- Worlds that are held don't run on their own.

### The tutorial
**New campaign** opens a window with a box to tick: "New to TerrorTopia?". It is ticked from the start for whoever never had a campaign. It also asks for the difficulty, see "The campaign". With the tick, the middle world of the outer ring is a Novitiate, a world to learn on, and the others can only be reached once it is captured.

- **The world is small and forgiving**: one settlement of five buildings, weaker locals, smaller waves that come further apart, a single patrol, and more resources at the start, with enough organic material for a first army. The mission is the usual one, to destroy the settlement.
- **There are nineteen lessons**: the camera, pausing, stone, timber, supplies, towers, a wall with a gap, the Barracks, a scout, first contact, the first wave, the Laboratory, Grafting, four Breakers, the Chapel of Trajectories, Heavy Loads, an upgrade of a Gun Tower, twelve Marksmen, and the settlement. Notes before the expedition, at the landing and after the capture explain the campaign.
- **The task stands over the map** in a few words, such as "Build a Stone Cutter", and an arrow points at the button to press next, or at the building to click, which then has a frame and its name. If that is out of view, the arrow is at the edge and shows where to go.
- **The box of the mission has the details**: the lesson with how to do it and the keys, how far along it is, and the last two with a tick.
- **The quartermaster comments** at the top left, two or three short lines, one after the other. A click goes on to the next. Afterwards only the picture stays, and a click on it shows the last lines again. It never stops the game, and nothing one has to know is only said there.
- **It goes on by itself** once the task is done and the quartermaster has finished. What was done early counts. The player can do anything else at any time, hide the task with F9, or end the lessons in the menu.
- **Losing it costs no charter.** It can be tried again as often as needed.
- Once captured it is a world like any other, only easier, and a retaken one has no lesson.

## Core pillars
1. **Every building matters twice** — functionally useful (economy/production) AND physically reshapes horde pathing.
2. **Escalating hordes force periodic "wall audits"** — you must keep re-evaluating your maze as the map and wave size grow.
3. **One world, one life** — losing the Town Hall loses the world, and on a new one also one of the three charters of the campaign.
4. **Readability over realism** — however much is going on, the player must read "wall," "turret," "economy building," "horde" at a glance from a top-down/iso-ish 3D camera.

## Open questions and decisions
Open questions are [issues](https://github.com/ergooding/quadrillions/issues). Choices already made, and why, are in [DECISIONS.md](DECISIONS.md).
