# The materials: a style guide

Everything that is built or alive is made of metal, wood, cloth, flesh or stone. A material is not only a look: how it moves, burns and sounds belongs to it, so that nobody has to decide that for each new thing. Read this before you model something, give it a sound, or change a material.

Why: "What something is made of follows from its model", "Buildings are metal, wood is dark and oiled, and clay is modeled" and "Sounds are modeled as several things that happen" in [DECISIONS.md](../../DECISIONS.md). What stands here goes back to them. The columns "Never" and "Sound" are partly an agent's words, and Evan may change them.

## The five

| | Looks like | Belongs on | Never | Sounds like |
|---|---|---|---|---|
| **Metal** | brushed, with dents, and rubbed bright in spots and along edges. Only there does it mirror sharply | most of the player's buildings, weapons, machines, armor | smooth chrome all over, or rust on what locals own | plates that clank and give way |
| **Wood** | dark and oiled, with grain | beams, posts, rims and handles of the player, machines and houses of locals | orange or fresh planks, or walls of the player's buildings | beams that creak, knock and splinter |
| **Cloth** | soft folds that stir in the wind | clothes, flags and awnings of locals. On the player's side hardly any: a flag, a rag, an apron | roofs and hoses of the player | flaps, rustles, tears |
| **Flesh** | clay modeled by hand: thick, rounded, with thumb marks, softly lit. Wet where it is raw | the player's units, and on buildings what an upgrade grafts on | thin limbs, shiny plastic, or gore on locals | squelches, slaps, bubbles |
| **Stone** (`rock`) | clay as well, but dry: brick, cut stone, shingles | buildings of locals | the player's buildings | cracks dry, and grit runs down |

- **One material leads.** A thing should be known by its largest material from the game's camera, and the others are accents.
- **Friend from foe:** wet flesh on bolted steel is the player. Clean cloth, stone and wood in good repair are the locals.
- Which color of `kit.py` shows which material is `SURFACE` there. How to model with them is in [art](../../art/CLAUDE.md), and how they take the light in `scripts/effects/materials.gdshaderinc`.

## What a thing is made of

- **Its model decides.** `art/made_of.py` measures after every export how much of the surface shows each material and writes `made_of.tres`. It prints what changed: read that. Never edit the file.
- A building counts as its largest material that isn't flesh. A unit or local is flesh as soon as `living_from` of it shows.
- If the result is wrong, look at the model first. Only overrule it with `material` in the data file if the model is right, and write the reason into [DECISIONS.md](../../DECISIONS.md).

## What a material's file has

| Property | Says |
|---|---|
| `tiles` | which tiles of `made.png` show it |
| `living_from` | the share from which a body counts as it |
| `flammability`, `burn_time`, `heat` | how it burns, see [fire](../../scripts/fire/CLAUDE.md) |
| `is_poisonable`, `conducts` | whether [poison](../elements) works on it, and how much longer a shock stuns it |
| `hit`, `blow` | the `SoundKind` of a shot and of a blow by hand that lands on it |

For something new that follows from a material, such as damage by acid, add a property to `scripts/substance.gd`, set it in every file, and let the rule ask `made_of()`. Never ask for an `id`.

## Sounds from materials

Read [sound](../../scripts/sound/CLAUDE.md) first. There are two sides, and they come from different places:

- **What happens to it**, a shot or a blow that lands on it, follows from its one main material: `hit` and `blow`. There is nothing to do for a new unit or building.
- **What it does itself**, its step, its blow and its death, is stacked from **all** of its materials and its moving parts by `art/stacker/`.

The Stalker, the Breaker and the Strider sound like this: look at theirs for an example. New units are stacked too. The other units still have sounds made by hand, and replacing those is issue [#77](https://github.com/ergooding/quadrillions/issues/77). Evan listens before a sound that is in the game is replaced.

### The parts

| Part | Give it to | Moving | Landing | Breaking |
|---|---|---|---|---|
| `metal` | plates, tools, armor | small clanks | a clank, and pieces that rattle | plates that give way |
| `wood` | beams, handles, shields | creaks | a dull knock | splinters |
| `cloth` | clothes, sails | flaps | a soft pat | tears |
| `clay` | **flesh** | squelches | a slap | bursts, bubbles |
| `bone` | claws, spikes, teeth | taps | several clicks | crunches |
| `servo` | motors in joints | whirrs | runs out | winds down |
| `piston` | rods and pneumatics | hisses | thumps home | pressure escapes |
| `gears` | clockwork, ratchets | ticks | catches | teeth come loose |
| `hose` | tubes with goo | gurgles | gurgles | sprays |
| `maw` | mouths | breath, a growl | a grunt | a last groan |

The first four are materials, `bone` is flesh that is hard, and the rest is what moves, which no surface shows. There is no part for stone yet, because nothing of stone walks: its hits are `chip` in `art/sounds.py`.

### Bundle the sounds of a unit

1. **Start from the model**: `python3 art/made_of.py parts <model>` prints the materials with amounts from 0 to 100.
2. **Add what moves**, by what one can see on the model: a hose, a piston, a mouth. If it isn't on the model, it isn't in the sound.
3. **Let two or three parts lead**, at 60 to 100, and keep the rest below 45. With everything at 100, all units sound the same. Ask which part one would know it by with closed eyes, and give that the most.
4. **Write it into `art/stacker/units.json`** with `kind` `"unit"`, and its `size`: 1 is a Worker, 3 the Behemoth. Size makes everything lower and longer by itself, so don't lower the pitch as well. A part can be `{"amount": 60, "pitch": -3}`, in semitones, to set it apart.
5. **Say which files come out of it** in `art/stacker/game_sounds.json`:

   ```json
   "breaker_step": {"from": "breaker", "as": "unit_step", "heard": -14.4, "files": 8},
   "breaker_strike": {"from": "breaker", "as": "unit_strike", "heard": -10},
   "breaker_strike_many": {"from": "breaker", "as": "unit_strike", "count": 6, "heard": -12},
   "breaker_strike_close": {"from": "breaker", "as": "unit_strike", "heard": -10.4, "deep": 0.8},
   "breaker_death": {"from": "breaker", "as": "unit_death", "heard": -9, "files": 4}
   ```

   `heard` is how loud it comes out. Take it from a sound of the same kind that is in the game. If that is too loud to make without squeezing, lower it, and add the difference to the `makeup` of the `SoundKind`. `deep` is the weight behind a blow, for its `close`: 0.35 for a small unit, 0.8 for a large one.
6. **Make them**: `python3 art/sounds.py breaker_step breaker_strike breaker_strike_many breaker_strike_close breaker_death`. If one is `squeezed` by more than 3, lower its `heard`.
7. **Put each into a `SoundKind`** in `resources/sound_data/`, copied from one that is alike, such as `maul.tres` for a blow or `step_heavy.tres` for a step, and those into a `SoundSet`, which the unit names under `sound`. Units that are alike share one.
8. **Listen before you add another part.** Evan can do that and change the amounts on the tab Stacker of the [unit editor](../../editor/CLAUDE.md), which knows all of `units.json` after its next update. Say what you couldn't judge.

### What makes it good

- **Several things happen, each at its own time.** A blow is a plate, a body behind it and a hiss after it, never one noise made louder.
- **Metal clanks and crushes.** No clear note, which rings like a bell, and no low tone that falls, which drums.
- **What repeats is low, dull and soft.** Steps stay under about 1,000 Hz, and motors never squeak. What happens once, such as a death, may be bright and long.
- **Large is low, slow and has a late part**: something still rattles or drips after the foot is down.
- **Keep sides apart**: wet and hissing for the player, dry, wooden and made of clean metal for the locals.

## A new material

1. A tile in `art/materials.py` and `MADE` in `kit.py`, see [art](../../art/CLAUDE.md).
2. A file here with all the properties above. `made_of.py` stops if a tile belongs to no material.
3. A `hit` with `close`, `many` and `afar`, and a `blow`.
4. A part in `PARTS` in `art/stacker/stack.js` that can `move`, `land` and `crack`, and its name in `STACKED` in `made_of.py`.
5. A row in the tables above, and an entry in [DECISIONS.md](../../DECISIONS.md). A sixth material is Evan's to decide.
