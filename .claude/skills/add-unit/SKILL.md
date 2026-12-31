---
name: add-unit
description: Add a new player unit to TerrorTopia from a description, step by step, from its role and numbers to its model, sounds, tests and handbook. Use for /add-unit, or when Evan describes a unit they want in the game.
---

# Add a unit

Evan describes a unit, and you build all of it: what it is for, its numbers, orders, model, sounds, upgrades and texts. Work through the steps in order. Each one says what must be true before you go on.

The rules are in the `CLAUDE.md` files, and this file says when you need which. Read them, because they change more often than this list. The Warden and the Grinder were made this way: search for `warden` and `grinder` to see everything that a unit touches.

## 1. Pin down what it is for

1. Read [scripts/units](../../../scripts/units/CLAUDE.md), [scripts/abilities](../../../scripts/abilities/CLAUDE.md), [resources](../../../resources/CLAUDE.md), the [combat README](../../../resources/combat/README.md), and in `DESIGN.md` "Sizes", "Armor and damage" and "Training and units". Search `DECISIONS.md` for units like it.
2. Write down in a few lines:

   | | |
   |---|---|
   | Job | What the player does with it that no other unit does |
   | Neighbors | The unit just below and just above it, and how it differs from each |
   | Size, job, damage type, armor | From the combat tables. Size decides the price, health and damage |
   | Where from, and what it needs | Barracks up to medium, Factory above. Each size has a step it needs, and nothing may shortcut that |
   | Looks | Evan's own words, kept word for word. They are the checklist for step 5 |

3. Look at the units that are set aside (`is_retired`). If one already does the job, ask Evan whether to bring it back instead.
4. **When to ask:** if it only combines parts that exist, go on. If it needs a new system or changes a core mechanic, show Evan a short design first, unless they said to build it. Everything that you picked and Evan didn't say is **Unconfirmed** in `DECISIONS.md`, the name included.

*Done when* you can say in one sentence why a player would train it instead of its neighbors.

## 2. Find the parts

1. Go through the parts in `scripts/abilities/`. Most units are a mix of what is there.
2. If one nearly fits, give it a setting. The shield wall is `BlockAbility` with `is_on_order`, and the blast of the Grinder a sweep with a `look`. Only then think about a new part. Never check for an id.
3. A new order needs: a value at the **end** of `UnitOrders.Command` (saved games keep the numbers), `able_to`, a reason for refusing, `give`, a button in `HUD.UNIT_ORDERS` with a free key and an icon, and `walkers_for` if walking buildings take part.
4. What a unit remembers goes into `PlayerUnit.SAVED`, and `refresh` and `restore` must take it on.

## 3. Data

1. `resources/unit_data/<id>.tres`: copy the nearest neighbor. Its story is in the voice of the quartermaster ([scripts/help](../../../scripts/help/CLAUDE.md#the-voice)). Its letter must be free on the page of the building that trains it.
2. A row in `resources/combat/units.csv`. Leave health and damage empty unless you have a reason, so that they follow from size and job.
3. The `TrainAbility` of its building.
4. Four upgrades in `resources/unit_upgrades/`: steps 1 and 2, then `3a` and `3b`, of which the player gets one. The letters must differ.
5. An icon in `scripts/ui/icon_art.gd`, for the unit and for each new order. Look at those of its neighbors, they have to be told apart at a glance.

## 4. Sound

Read [scripts/sound](../../../scripts/sound/CLAUDE.md). Every sound models several things that happen, not one.

1. A `SoundSet` that exists may fit. Otherwise stack its step, blow and death from its materials, after the model is made: [Sounds from materials](../../../resources/materials/CLAUDE.md#sounds-from-materials).
2. A new gun or blast is a recipe in `art/stacker/units.json` and `game_sounds.json`, made with `python3 art/sounds.py <name> <name>_close`. It says if one is too loud.
3. Listen for the order of things: what builds up comes before the shot, and what falls down after it. Evan found the first Grinder backwards. A `build_up` in the `ShotLook` is heard during the `wind_up`.
4. Add the unit to `GROUPS` in `art/shaper/build.py`, or the unit editor leaves it out.

## 5. Model

Read [art](../../../art/CLAUDE.md) and [the style guide of the materials](../../../resources/materials/CLAUDE.md). The function for the unit goes into `art/grafted.py`, with `person` from `cult.py`.

- **What Evan likes:** more metal than wood, dark oiled wood, very little cloth, chunky clay for flesh, tubes and pistons, original designs only. Globs with some clear muscle beside them, see [Muscle against globs](../../../art/CLAUDE.md#muscle-against-globs).
- Flesh is the color of flesh unless Evan says otherwise. What is sewn on from others has colors that clearly differ from it.
- It has to be known from above and far away. Give it one large shape that no other unit has.
- Every movement says what it does. For anyone who shoots, reloading fills the time between two shots.
- A graft shows every upgrade. If one takes something off, it puts something better there.

**Look before you export.** All poses take several minutes, a handful takes twenty seconds:

```bash
cd art && python3 ../.claude/skills/add-unit/quick.py grafted.<name> /tmp/<name>.glb idle:0 walk:.25 attack:0 attack:.5 idle:0+1 idle:0+1,2,3a
```

`attack:.5` is halfway through a blow, and `+1,2` puts grafts on. Then `look.tscn` beside that script takes a picture with the shaders of the game; `look.gd` says how to call it. Compare it with Evan's words from step 1, one by one. Go around this until it is right.

Then export everything in the background, one process for each model: `ONLY="<name>" bash art/export.sh grafted`. It prints the `stride`. Put that times `size` into the data file, or the feet slide. The file should stay near 15 MB, and 20 MB is the most. The number of poses times their triangles decides that and how long the export takes, so about 45 poses of 5,000 triangles are the limit.

## 6. Test

Import first (`--import`), then run these side by side, each with a small scene that you don't commit:

1. **It loads**: the usual run from `CLAUDE.md`, and no `SCRIPT ERROR`.
2. **It fights**: against the crowd it is for, one that is too large, and heavy locals. Put its neighbors for the same price through the same fights. If one of them is better at the job, change the numbers. What the first two taught:
   - Locals fight from up to 1.2 cells away. A unit that holds its place needs a `range` of about 1.9, or they hit it and it never hits back.
   - In the open most locals walk on, and only a few fight a unit (`draws`, `holds`). To have everybody fight, raise both to 999 in the test.
   - The game only knows the locals of its map. Take the types from `HordeManager.enemy_types()`, and pass a building as the trainer to `UnitManager.spawn`.
3. **What is new works**: also while paused, and when given twice.
4. **It survives saving**: save, load, save again. The units in both must be the same.
5. **It looks right in the game**: a picture of it in a fight, selected with its orders, and of its button in the building. Turn the camera so that you see its front. With `RenderingServer.render_loop_enabled = false` until just before each picture, that takes a minute.

Write down what you didn't test, such as how it feels or sounds.

## 7. Texts

| File | What |
|---|---|
| `DECISIONS.md` | What Evan decided, and your picks as **Unconfirmed** |
| `DESIGN.md` | The tables of sizes, units, upgrades and keys, and a section for anything new |
| `resources/handbook/` | `abominations`, `sizes`, `terrain`, `research`, and `controls` for a new key. Search for the name of a neighbor to find the rest |
| `resources/tech_data/` | The description of the technology that unlocks it |
| `TECH.md`, `ROADMAP.md` and the `CLAUDE.md` of folders you touched | What changed there |

## 8. Push and show

1. Fetch, bring in what others pushed, run step 6.1 again, and push as `CLAUDE.md` says. Commit the `.import` files of new models and sounds too.
2. Update the [unit editor](../unit-editor/SKILL.md), so that Evan can turn the model, hear it and comment.
3. Tell Evan: a picture, where to train it, what it is good and bad at, what you picked yourself, and what you didn't test.
4. If a step here was wrong or missing, fix this file in the same push.
