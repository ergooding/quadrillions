# How the game has changed

The same scene in every version: a wave runs into two walls with towers, in front of the Town Hall. Each clip was filmed with the game as it was at that commit. The number of locals differs, because the first versions had smaller waves. The Town Hall is mended while filming, so that no clip ends early.

To add a clip, see [below](#adding-a-clip).

## 2026-12-22: First prototype
Boxes on a flat field, one resource and one kind of enemy. (`34a7e15`)

![Red boxes run around two gray walls to a yellow box](clips/2026-12-22-first-prototype.webp)

## 2026-12-22: Resources and a Barracks
Four hours later: five resources, deposits, the first units and an interface like in the classics. (`efd8422`)

![The same boxes, with trees and rocks and a framed interface](clips/2026-12-22-resources-and-barracks.webp)

## 2026-12-23: Generated maps
Large maps with height, water, forest and weather. (`492e2f8`)

![The boxes fight in the rain, on a green map with a lake](clips/2026-12-23-generated-maps.webp)

## 2026-12-27: Bigger swarms
More kinds of locals, new towers and units, fire, research and a campaign. (`7278c97`)

![Boxes of several colors and sizes attack, and some explode](clips/2026-12-27-bigger-swarms.webp)

## 2026-12-27: First models
Ten hours later, everything has a shape: buildings, walls, units, locals, trees and rocks. (`4712aa1`)

![Natives with limbs attack a base of real buildings](clips/2026-12-27-first-models.webp)

## 2026-12-28: Flesh and damage
Levels and ramps, squads that close the way, explosions that throw everybody around, and wounds that show. (`6b6a373`)

![Hundreds of small locals crash into a line of squads](clips/2026-12-28-flesh-and-damage.webp)

## 2026-12-28: Civilizations
The locals become city-states, kingdoms and industrial nations, drawn like a comic. (`ebc43ce`)

![A kingdom's red knights and soldiers charge the walls](clips/2026-12-28-civilizations.webp)

## 2026-12-28: The cult and the drone feed
The player's units are the people of a cult, die dramatically, and are watched through a drone's camera. The last stand-in buildings have models of their own. (`608277a`)

![The same charge, with rebuilt units and a camera effect](clips/2026-12-28-cult-and-drone-feed.webp)

## 2026-12-29: Strong towers, and room for the map
Towers hit far harder and locals last longer, so waves are larger and come further apart. The interface is lower and leaves more of the map in view. The upgrades of towers show what they do. (`0f01c24`)

![A kingdom charges the walls, seen past a slim top bar and a small console](clips/2026-12-29-towers-and-room-for-the-map.webp)

## 2026-12-30: Metal, wood, cloth and clay
Everything built and everybody alive is made of four materials that each take the light in their own way: metal mirrors, wood has grain, cloth stirs and clay looks shaped by hand. (`c1a2b9a`)

![A kingdom charges walls of wooden plates, under towers and past a Behemoth of clay](clips/2026-12-30-four-materials.webp)

## 2026-12-31: An 80s computer
The interface is a bunker console now, with green screens, brown keys and a large key for Pause. Blows of giants show where they land. (`c071a18`)

![Knights and a giant reach the walls, seen past a metal case with green screens and brown keys](clips/2026-12-31-80s-computer.webp)

## 2027-01-01: Rock, paper and scissors
Units and locals have a role now, and beat each other in a circle. Strong locals, like these knights, are larger and throw whoever stands in front of them. Raiders, pikemen and giants are new, but not in this scene. (`7292d8d`)

![Large knights in red press against the walls and a Behemoth of clay](clips/2027-01-01-rock-paper-scissors.webp)

## Adding a clip

Add one when the game looks or plays visibly different from the last clip, and at most one a day. Leave old clips as they are.

1. Push your change first, so that the commit is in `main`.
2. In Git Bash, from your worktree:

   ```bash
   bash docs/progress/tools/make_clip.sh HEAD short-name 400
   ```

   The last number is how many locals come. It takes a minute or two, and works on a temporary copy with saves of its own, so it doesn't touch anybody's game. It needs Python with `av` and `Pillow`.
3. Watch the clip.
4. Add it at the end of the list above with its date, one or two sentences on what is new, and the commit.

- **Keep it under 2 MB.** The size and quality are at the top of `tools/encode.py`.
- **Keep the scene the same**, so that clips can be compared. `tools/clip.gd` looks everything up by name and leaves out what a version doesn't have. If a change to the game breaks it, fix it so that it still runs on old commits.
- Longer videos of single features go in `media/`.
