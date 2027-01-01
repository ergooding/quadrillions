# Models

The game's models are made by Blender scripts, so that every agent can change them. Each script here writes `.glb` files to `resources/models/`. Never edit those by hand.

```bash
bash art/export.sh             # all of them, or name scripts: bash art/export.sh defenses worker
"$GODOT" --headless --path . --import
```

Without Blender, such as in the cloud, `pip install bpy` does the same: run a script with its Python as `export.sh` does, and `ONLY="name"` in the environment for a single model.

| Script | Makes |
|---|---|
| `materials.py` | The four materials of everything made or alive, not in Blender: `python3 art/materials.py`, with numpy and Pillow |
| `textures.py` | The textures of nature and the ground, not in Blender: `python3 art/textures.py`, with numpy and Pillow |
| `sounds.py` | The sounds, not in Blender either: `python3 art/sounds.py`, with numpy. See [sound](../scripts/sound/CLAUDE.md) |
| `stacker/` | Guns, marches and footsteps, stacked from what happens in them. `sounds.py` runs it. See [sound](../scripts/sound/CLAUDE.md) |
| `shaper/` | How Evan shapes sounds in the [unit editor](../editor/CLAUDE.md), and the scripts that put the result into the game |
| `music.py` | The music, with numpy and ffmpeg, from the sounds that `sounds.py` made: `python3 art/music.py`, `music_iron_tide.py` and `music_thin_soil.py` for runs, and `menu_music.py`, `menu_music_empty_channel.py` and `menu_music_lamplight.py` for the menu. All use `music_tools.py` |
| `icon.py` | The icon of the program: `python3 art/icon.py`, with numpy and Pillow |
| `pack.py` | Smaller files, used by the export |
| `made_of.py` | Measures how much of each model shows which material, which decides how it burns and sounds. `export.sh` runs it: look at what it prints |
| `kit.py` | Materials, shapes and the export, shared by all |
| `town_hall.py` | The Town Hall and everything it can become |
| `works.py` | The buildings that make something: the Stone Cutter, Forestry Station, Market and Habitat |
| `halls.py` | The buildings that train, research and launch: Barracks, Factory, Laboratory, Chapel of Trajectories, Masons' Cloister, Pilgrim's Waystation, Launch Pad |
| `defenses.py` | The wall and the four towers |
| `juggernaut.py` | All levels of the Juggernaut, whose legs the game puts together |
| `landscape.py` | Trees, rocks, their stumps and rubble, crags, pebbles, grass and reeds |
| `finds.py` | What units can take from the map, and what is left of it |
| `placeholder.py` | The stand-in for buildings without a model, one per footprint |
| `motion.py` | Joints, steps and poses, shared by everything that moves |
| `cult.py` | The people of the cult: bodies, arms, legs, mouths, hoses, chrome and wagons, shared by the two below |
| `worker.py` | The worker, the woodcutter and the quarrier |
| `slips.py` | Lists what somebody wears or holds that doesn't move with the part it is on |
| `peoples.py` | People, their gear and materials, shared by the three below |
| `city.py`, `kingdom.py`, `industry.py` | The soldiers, machines and buildings of a civilization. `ONLY="runner hall" bash art/export.sh city` makes just those |
| `elevator.py` | The Elevator |
| `grafted.py` | The Warden, the Grinder, the Revenant and the Impaler, newer fighting units with more metal, dark oiled wood and hardly any cloth |
| `abominations.py` | The player's other fighting units, vehicles included |

## Style

Buildings are clean colony machines, onto which bone and flesh are grafted as they get better. Units are people of the cult, see below. Why: "Buildings look like colony machines that get grafted with native parts" and "An upgrade keeps what was there" in [DECISIONS.md](../DECISIONS.md).

- **Natives are civilizations, and the player is the monster.** Natives are people with tools, uniforms and buildings that somebody takes care of. Never make them look tribal, animal or lesser, and borrow no symbols or dress of a real people. Everything soft and gross belongs to the player, with steel bolted on. So one can tell friend from foe.
- **The player's units are people of a cult** that belong to many species: a human frame, pushed far, with one thing grown or built out of all proportion. Each has the round, toothed mouth of their god, sagging hoses with goo, and angular chrome machinery (`feed`, `sac`, `pump`, `vent`, `armor`, `maw` in `cult.py`). Why: "The player's society is the cult of a monster god" in [DECISIONS.md](../DECISIONS.md).
- **Joints must show.** Arms need bones longer than the way to the hand, so that elbows bend, and hips, chest, head and wrists move one after another (`key` with a `lag`).
- Each civilization has its own shapes, materials and one color of cloth (`cloth`, the `color` in the data file). Roles should be recognizable across all three: the bomber carries something that burns, the medic has a green light.
- Use the materials in `kit.py`: grey `hull`, `pale` plates, yellow `paint`, warm windows (`glow`) and cyan lights. `tint` takes the `color` in the data file.
- What moves by power shows `chrome` rods, hoses and `fluid`.
- On buildings, `bone`, `flesh`, eyes and `core` only come with upgrades.
- Nature is dark and muted: teal trees, grey rock, brown soil. Bright colors are for what the player and the natives make.
- It must be readable from the game's camera, 22 units away at 55 degrees: a clear outline from above, and one bright color per type.

### Muscle against globs

Evan likes globby units, and wants clear muscles beside that. The Stalker does it by its proportions, and all other units in use by muscles one can count. Why: "Clear muscles beside the globs" in [DECISIONS.md](../DECISIONS.md). What worked on the Mauler:

- **Choose what is soft and what works.** One soft glob, such as a belly or a sac, and muscles on what lifts and hits. Lumps everywhere hide both.
- **Change the color at every joint**, as the Stalker does: raw red upper arm, forearm in the color of the type. A darker shade of the same color was not enough from the game's camera, and red beside purple was.
- **A muscle is a spindle, not a ball**: thick at one end, thin where it is tied down, and flat against what lies below. That is `strand` in `cult.py`. `brawn` is an arm of them, and `cut` of `leg` a leg.
- **Leave dark gaps.** Lay the muscles side by side over a thin core of `cleft`, and don't let them sink into each other, or they melt into one lump again.
- **Tie them to something pale**: `sinew` at wrists and heels, bone along the spine. All muscles of a group run towards the same spot, like a fan.
- **Few and large where the camera looks.** From 55 degrees up that is the shoulders and the upper back: three muscles a side still show at the usual distance, and those of the forearm only up close.
- **The one that works swells.** `brawn` makes the front of the upper arm thicker as the elbow bends, and the back as it stretches.
- **Clear the way.** The Mauler had a beam, a sling and two sacs over its back, which hid its best part. What an upgrade adds there follows the muscles, as its Hide does, or sits between them.
- **Use the shared parts** in `cult.py`: `thorax` for chest and back, `brawn` for an arm (`few` for a small unit), `cut` of `leg`, and `bundle` for any other limb.
- **Pick the red by the type's color.** `gum` is lost beside orange and red, so those types have the darker `lean`.
- **Not every body needs it.** On the Grinder the body stays soft and only the arms that work are muscled.
- **It costs triangles**: about 50 for a muscle of 6 sides. Take them from what is made of tubes: `bead` is a small ball for a third of the price, `ring` a closed ring, and `steps=1` or `2` makes a `tube` cheaper.
- Look at it from three sides, front, back and from 22 away, next to the Stalker. What only shows up close is not worth its triangles.

### Every part has a job

However monstrous it is, everything on a unit must look as if it does something. Why: "Monstrous, but everything has a function" in [DECISIONS.md](../DECISIONS.md).

- Before you add a part, say in a few words what it is for. If one can't guess it from the picture, change its shape.
- **Style additions that fit the character are welcome** without a job, like the small hooked legs along the Stalker's tail. Say what they tell about the character. What does neither is left out.
- **Metal is a machine one can name**, in `cult.py`: `armor` over what must not be hit, `vent` where an engine or a gun gets hot, `pump` where hoses start. `greeble`, with its random panels, says nothing: only units that are set aside still have it.
- **A piston spans a joint.** With both ends on the same bone it moves nothing.
- **A tank feeds something**, through a hose one can follow. So does what an upgrade adds.
- **Extra limbs, eyes and heads do work**: the Marksman's thin arms hold spare shells, and the Warden's second head watches its back.
- Mouths eat, and what they eat fills the tanks. One is enough, unless a second has work of its own.

### Hoses have two ends

A tube that connects things shows where it starts and where it ends. Why: "Tubes have a clear start and end" in [DECISIONS.md](../DECISIONS.md).

- Use `feed(a, b)` in `cult.py`. It puts a socket at both ends, and the hose leaves one and enters the other straight. `slop`, the older hose, does not, and only units that are set aside still have it.
- An end is a spot on a surface and the way that faces. `sac` returns the one on its cap, `cuff` puts a band around a limb, and `land` finds the outside of a shape. For a machine, give the spot and the way yourself.
- Both ends move with the part they are on, so make them with `B.c`, `B.way`, `q` and `H`, never with a bare `V((...))` added.
- Choose ends that say what it does: from a tank to the arm it drives.
- Tongues, feelers, tails and drips are not hoses, and may end in a point.

## Rules

- One unit is one cell. The front faces -Y, towards the player. On a building that is where its door is and units come out, and the game points an arrow at it. The player can turn buildings, so no side may be left bare. A building stays within its footprint. Only the thin tips of the Town Hall's roots reach past it, less than a cell and no higher than one steps over.
- What must move or appear by itself is a `part` with a name. `BuildingLook` lists the names and what they do.
- There is one material for models, `building.gdshader`, and `swaying.gdshader` for plants, which reads the same data. Color, light, gloss and what breathes are stored in the mesh, so a new `mat` needs no work in the game, and thousands of pieces can be drawn at once.
- Keep walls near 1,000 triangles, towers near 5,000 before improvements and 16,000 with all of them, and a pose of a unit near 4,000.
- **What moves is one mesh per pose**: `walk_00` and on, `attack_00` and on, `work_00` and on, and `idle`, `idle_01` and on. Those who form a shield wall also have `guard_00` and `jab_00` and on, which take the place of idle and attack in it (`wall` of `person`). Make creatures with `person` in `cult.py` or `creature` in `motion.py`, which print the `stride` for the data file. A wrong stride makes feet slide.
- **A movement tells a story**, such as grab, tear loose, eat, wind up. Write it with `p.do(rest, act=[...], idle=[...])`: the moments of a part between two blows or in a round of work, and in a round of idling. Pose 0 of an attack is the moment it lands. Let blows speed up (`"in"`) and throws slow down (`"out"`), hold still before and after, and give each story one big gesture, because small ones are lost from the game's camera. Why: "Movements show what somebody or something does" in [DECISIONS.md](../DECISIONS.md).
- **What somebody wears or holds moves with the part it is on**, in every pose: a helmet turns with the head, and a blade with its shaft. Place it as seen from that part, and turn it too: `with p.on(*p.head):` for the head of a local, `q(...)` and `H` for the head of one of the cult, `B.c(...)` and `B.way(...)` for the chest, `B.h(...)` for the hips. A bare `V((...))` added to such a spot stays behind when the part turns. After a change, run [slips.py](slips.py) as it says at its top: it lists what slips. Why: "Gear moves with the body" in [DECISIONS.md](../DECISIONS.md).
- A type with `idles` fills all of the time between two blows. One without them is made the old way, with `key`: at 35% of the poses it must be back at rest, because the game stands idle from there until the next swing.
- **What moves on a building** by itself is a named motion made with `moves` in `kit.py`, a function of time per part: `train`, `research`, `run`, `batch`, `done`, `launch`, `away`, `land`, `fire`, or for the Town Hall `dig`, `grow` and `grip`. `BuildingLook` says when each plays. It must begin and end the same, because the building rests there. A part rests the way it is at the beginning of the first movement that has it, so give a part a size of 0 there if it only shows while something happens.
- **Show the work where the camera sees it**: something 1 high hides 0.7 behind it. Put the action at the front or on top, and what is high at the back.
- Nothing may float: whatever sits beside a machine needs a bracket, a rod or a hose that one can see.
- `export` packs every file (`pack.py`), so poses cost less than half of what they would. Keep a unit near 15 MB.
- **What a giant loses as it gets hurt** is made inside `with p.breaks(.3):`, which means that it falls off when 30% of the health is gone. `p.breaks(-.3)` makes what only shows from then on, behind it: a frame, the works, the crew. Spread them from .12 to .86, take the large parts that change the outline, and leave something that can still move and fight. What `p.on(*p.head)` makes, the whole head, comes off the dead by itself.
- **The blow of a giant ends at `arm_length`** in its data file, and at a height below 1.4, or it passes over walls. When you change its attack, measure both again. Its shots and rays come from there too, so don't model them.
- **What an upgrade adds to a unit** is made inside `with p.graft("1"):`, at the end of the function, from the same joints as the rest. It is only added, never taken away, and must be seen from the game's camera.
- **Everything made or alive is of metal, wood, cloth or clay**, which is flesh, bone, brick and stone. How each looks and where it belongs is in [the style guide](../resources/materials/CLAUDE.md): read it before you model. In the tiles `steel` and `rivets`, alpha says how much: .5 is plain, above it polished, below it grimy. Clay moves a little as if it were touched between pictures. Why: "Buildings and units will be made of metal, wood, cloth and clay" in [DECISIONS.md](../DECISIONS.md).
- **The player's buildings are metal**: `hull`, `pale`, `tint`, `paint` and `chrome`. Wood (`carved`, `plank`) is only for beams, posts and handles, and cloth is rare, such as a flag or one rag. Clay is thick and rounded, like something rolled between two hands. Why: "Buildings are metal, wood is dark and oiled, and clay is modeled" in [DECISIONS.md](../DECISIONS.md).
- **What is open is of `hole`**: muzzles, doorways, slots, the recess of a window, the inside of a mouth. No light falls on it, so a flat piece looks deep. `black` and `night` are for dark things that are solid, such as cables, tires and stripes. Why: "Holes are dark, and nothing shines in them" in [DECISIONS.md](../DECISIONS.md).
- **Every material shows a tile**, one of `MADE` (painted by `materials.py`) or, for nature, of `SKINS`: the one that `SURFACE` in `kit.py` has for its name, or the `skin` it is given. Shapes from `kit.py` lay the tile on by themselves, along a limb and around it, so that it stays in place when the limb moves. `black` and lights stay plain. A tile holds light and dark, not the color, so use one there is before you paint another.
- **What is painted reads from afar as nothing**, because it blurs. What must be seen from the game's camera is still a shape or a color.
- **Each unit wears a hide of its own**, one of the last tiles of `MADE`: `folds`, `warts`, `scales`, `stripes`, `spots`, `patches`, or `veins` for what is soft and thin. Say which with `wears` of `person`, such as `wears={tskin: "scales", paunch: "veins", **FLESH}`. `FLESH` gives raw muscle its strings. Without it a unit is of plain clay. Marks must be smaller than the limb they are on, or one doesn't see them, and dark ones show best from afar. A new hide goes to the end of `MADE` and into `flesh.tres`. Why: "Each unit has a hide of its own" in [DECISIONS.md](../DECISIONS.md).
- **Tiles of natives are clean**: brick, cut stone, shingles, riveted iron. Rust, dirt, moss, patches and veins are for the player and for nature.
- A new tile of nature is a function in `textures.py` and a name at the end of `SKINS` there and in `kit.py`. One of the four materials goes into `materials.py` and `MADE`, and its place there decides how it is lit, see `materials.gdshaderinc`. Set the number of slices in the `.import` file too.
- Models are made whole. Damage comes from the shader, so don't model any wear.
- **A tower must work inside a wall**, which hides everything below 1.26: put the turret and what upgrades add above that. No barrel may point along the view of the camera, 55 degrees up, or one only sees a hole.
- **Something grown with hollows, such as a skull, is a `sculpt`** in `kit.py`: ovals and bars that melt into one surface, with others cut out of it.
- A `barrel` kicks back by itself, as far as `kick` in its `ShotLook` says. With a `kick` of 0 the model moves it in `fire`, as the Scatter Tower, the Gun Tower and the Mortar do. Several of them, `barrel_2` and on, go off one after the other with `in_turn`. That fits into the time between two shots, however short it gets.
- A turret is a head on a neck. **What an improvement adds shows what it does**, in the same way on every turret, and one can count its levels: damage makes what it shoots bigger (a wider barrel, a mouth around it, a throat that shoots along), speed gives it hands that load it (one, two, and a heart that drives them), range gives it one more eye on a stalk per level and a longer barrel, and fire is a flame that burns at its mouth. The skull of the Scatter Tower has its own: meat and a pair of horns per level for damage, an autoloader per level for speed, and only the eye for range. So has the Mortar: tusks, horns and sinew per level for damage, and heavier rounds, a bellows, another one and a heart that drive its swallowing for speed, and one more piece of neck with an eye on it per level for range. And so has the torso of the Gun Tower: sinew, a pair of horns and a more elaborate barrel per level for damage, one more gun in its row per level for speed, and an array of lenses on a stalk per level for range. All of it moves in `fire`. A part of an improvement can be called `speed_1_arm`: what comes after the level is free. Why: "Upgrades of towers show what they do" in [DECISIONS.md](../DECISIONS.md).
- **The game draws models like a comic**: light in hard steps, strong colors, outlines. So shapes must read by their outline and by flat areas. Large bevels and clear edges show, and fine relief gets lost or turns into a tangle of lines. See "The comic look" in [TECH.md](../TECH.md).
- **Flesh is gross.** It drips, blisters and stretches: use `drip`, `string`, `blister` and `sheet` from `kit.py`. Veins, blotches, the wet shine and the ripples come from the shader for everything of `flesh` or `skin`. The first level of a building stays a clean machine, so that the player sees the flesh take over. Why: "The style leans into gross body horror" in [DECISIONS.md](../DECISIONS.md).
- Legs should look quick: three to five strides a second for small ones, and one and a half to two for big ones. That is speed / (`stride` in the data file). Above six a second they only flicker. For quicker steps, raise the share of a stride that a foot is down.
- **A wall is 1.5 high and the measure for everything.** Common creatures are about half of that, and only big ones look over it. Set `size` in the data file, and multiply `height`, `radius` and `stride` by it.
- **A building that walks** has loose legs instead of poses, because few of them are big and seen up close. `WalkerLegs` says which parts it needs and moves them so that feet stay where they stand.
- Things of the landscape are one mesh without parts, because thousands are drawn. Keep trees and rocks near 300 triangles, and grass near 30. Broad trees with caps may have 1,000, because there are few.
- To use a model, set `model` in the data file. For the landscape that is the file of the `SceneryPart`.
