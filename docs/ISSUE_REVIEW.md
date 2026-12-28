# Issue review

**Since then**, on 2026-12-28: the Lobber, Mender, Martyr and Behemoth became vehicles and a giant that close the way, the Strider was added, a Factory replaced the Flesh Vat and the Grafting Hall, deposits run out, repairs need a worker, and a single run is either Waves (called skirmish below) or Exploration. [DESIGN.md](../DESIGN.md) has the current state.

All 20 open issues were worked out and built on the branch `issues-autonomy` on 2026-12-27. The branch was merged into `main` later that day, and no issue is closed by that. For each issue this file says what was recommended, what was built, how it was checked and what to judge.

Evan's direction was a hybrid of 4X and roguelike, whose levels combine unit-based RTS and tower defense in the way of They Are Billions. **All choices below are Claude's and unconfirmed.** The reasons are in [DECISIONS.md](../DECISIONS.md) under 2026-12-27, and how everything plays is in [DESIGN.md](../DESIGN.md).

## How it fits together

A **campaign** is a sector of thirteen worlds with three charters to lose. Each **world** is one run with a **mission**. Within a run, waves of **natives** come to a base whose layout is the maze, and the player gets ahead through **research**, **upgrades**, **government** and **abominations**. What is captured, and what is sent to **orbit**, helps the next expedition.

## A quick tour

Everything is in `main`. Start the game as usual.

1. **Skirmish** (about 25 minutes): eight waves. Build Gun and Scatter Towers, and upgrade their damage, speed and range one by one. Build a Laboratory (S) and research Siegecraft for the Mortar. Pause to see how the preview shows the next wave.
2. **Campaign**: pick a world in the outer ring, add cargo and launch. After a capture, pick a doctrine and build infrastructure.
3. **Handbook**: press F1 at any time.
4. **Debug mode**: send a batch of 2000. Give Scatter Towers beside a forest the Fire upgrade and watch it burn.

## The questions that matter most

1. **Does a campaign feel right as a run of its own**, with three charters, thirteen worlds and nothing that carries over to the next campaign? (#19)
2. **Is the difficulty right?** It was only tuned with a simple scripted player. (#11)
3. **Should the tech tree stay the same on every world**, or offer random picks? (#17)
4. **Are the names and the look right**, such as Forager, Behemoth and Flesh Tithe? (#2, #7)

---

## The world above the levels

### #19 Capturing worlds as the progression between levels
- **Recommendation:** a campaign that is a long roguelike run. It has the map and expansion of a 4X game, and it ends.
- **Built:** a sector screen with four rings of three worlds around the Cradle. Worlds differ in kind (Verdant, Highlands, Fenland, Barrens), map, weather, natives, mission, danger and yield. A captured world opens the ones it is linked to, yields resources after every expedition and holds one of five pieces of infrastructure. After each capture the player picks one of three doctrines, out of eight. A lost expedition costs its cargo and one of three charters. The campaign is saved after every step.
- **Checked:** 400 generated sectors, in all of which every world can be reached. Saving and loading, a broken-off expedition, losing after three charters and winning in five expeditions were scripted. The real scenes were run from menu to sector, to a run, to its end and back.
- **To judge:** the length of a campaign, and that held worlds are never attacked.

![The sector, with doctrines to pick from](images/sector.jpg)

- **Where:** `scripts/campaign/`, `scripts/ui/sector_screen.gd`, `resources/campaign_data/`, `world_types/`, `doctrines/`, `infrastructure/`

### #12 Faction economy beyond a single world
- **Recommendation:** one stockpile in orbit that links the worlds, with limits on what can be moved.
- **Built:** the Launch Pad (V, after Supply Lines) sends 100 of a resource up or brings it down, for a fee and with a wait. What is up there is safe, even if the world is lost. Expeditions take along up to 150 of each resource. The stockpile pays for infrastructure and grows with the yields of held worlds.
- **Checked:** scripted launches both ways, the limit, and what remains after a loss.
- **To judge:** worlds don't keep running while the player is elsewhere, and only yield resources.

### #18 The tech tree drives missions
- **Recommendation:** the suggestion in the issue. Each branch ends in a project, and completing one during the last assault wins the world.
- **Built:** seven missions made of three kinds of goal: survive, finish a project, export. Starting a project brings the final assault within 45 seconds. Without a fixed end, waves go on and grow. A tracker at the top right shows progress.
- **Checked:** a project win and an export win were scripted, and scripted players finished whole survival missions. Resources that are brought down and sent up again don't count twice.

### #17 Tech tree within a level
- **Recommendation:** a fixed tree that starts over on every world, since planning is the core of the game. Chance is in the worlds, waves and doctrines.
- **Built:** 15 technologies in three branches. **Arms** unlocks towers, **Flesh** unlocks abominations, and **Colony** unlocks orbit and helps the economy. A run has time for about one whole branch and parts of another.
- **Checked:** order, costs, locks and effects were scripted.

### #5 Research
- **Recommendation:** a building to defend, rather than a menu.
- **Built:** the Laboratory (S) works out one technology at a time, for 40 to 60 seconds, or 180 for a project. More Laboratories work side by side. It costs money and other resources, and can be ordered while paused.
- **Checked:** scripted, stopping and refunds included.

### #15 Government actions through the Town Hall
- **Recommendation:** trade-offs that can be switched, rather than bonuses to buy.
- **Built:** a Government page on the Town Hall. Four policies give something and take something: Rationing, Martial Law, Forced Labor and Flesh Tithe. Two orders work at once: Levy (money now, less income for a while) and Militia (Maulers). Higher Town Halls allow more.
- **Checked:** scripted: slots, waits, effects and taking back.

![Government](images/government.jpg)

## The base

### #14 Different Town Hall upgrades
- **Recommendation:** three ways that rule each other out, on the same footprint.
- **Built:** Town Hall II leads to **Town Hall III** (money), the **Citadel** (much health, and it shoots) or the **Governor's Palace** (population and three policies).
- **Checked:** scripted for the Citadel, and a scripted player used the Palace in whole runs. Town Hall III has not been played.

### #16 Tower upgrades
**Replaced** later that day by three kinds of tower with separate upgrades for damage, speed and range, as Evan asked. See DECISIONS.md. What was here before:
- **Recommendation:** branches into other kinds of tower, unlocked by research, and the same footprint so that the enemies' ways don't change.
- **Built:** Tower II leads to **Tower III and IV**, the **Mortar** (whole groups, far away, over cliffs, nothing close) or the **Flame Tower** (short reach, burns everything in it). Tower IV, the Mortar and the Flame Tower need research.
- **Checked:** the locks, the branches, and undo after a branched upgrade.
- **To judge:** Tower IV used to need no research.

![The three ways on from Tower II, at the bottom right](images/tower-branches.jpg)

### #13 Actions for each building
- **Recommendation:** work the actions out from a building's parts, instead of a second list in data files that could disagree with them.
- **Built:** every building now has actions of its own: training, upgrades, research, government, launches, **Repair** (G, half the cost for full health) and **Target** (T, for everything that shoots). They work on groups and while paused, and long lists open pages.
- **Checked:** the pages and keys of the HUD were scripted and looked at in screenshots.

### #6 Buildings for money and supplies
- **Built:** the **Habitat** (I) provides supplies. The **Market** (G) brings in money, and every further one brings in a fifth less than the one before, so that income doesn't snowball.
- **Checked:** the falloff and the amounts were scripted.

### #4 Population and supplies
- **Recommendation:** only units count, not settlers. A shortage must hurt at once but be repairable.
- **Built:** if supplies fall below what is in use, units hit less hard, and training, building and extraction slow down, in proportion. Nobody dies. The supplies turn red, and the tooltip says what it does.
- **Checked:** scripted by removing supplies.
- **To judge:** whether nobody should die of it.

### #1 Further factories
- **Built:** the **Flesh Vat** (X, after Grafting) grows large abominations, and the **Grafting Hall** (Z, after Symbiosis) makes specialists.
- **Checked:** locks and training; scripted armies used the Flesh Vat.

### #2 Abominations
- **Recommendation:** each has one job that is easy to tell. The enemies are natives, not zombies.
- **Built:** **Behemoth** (a living gate), **Lobber** (splash in a high arc), **Mender** (heals), **Stalker** (fast) and **Martyr** (bursts), beside the Mauler and Spitter. The Zombie is now the **Forager**; its id in the data files is still `zombie`.
- **To judge:** names and roles. The looks are still placeholder shapes with an icon each.

## The enemies

### #7 More enemy types with drops
- **Built:** **Skitter**, **Hulk**, **Slinger**, **Bloat**, **Shaman** and **Matriarch**, beside the Forager. Each drops organic material and more of what fits it; the table is under "The natives" in DESIGN.md. Which ones come depends on the world, the wave and the seed.
- **Checked:** 60 of each reached the Town Hall. On nine maps of three kinds, all types arrived from every settlement, with and without a ring of walls.

### #8 Special behaviors
- **Recommendation:** parts that any type can have, and that never change its way, or the route preview would be wrong.
- **Built:** armor, shooting, mending, bursting and broods. The player's units use the same parts.
- **Checked:** each in a scripted fight.

### #9 Larger swarms
- **Recommendation:** aim for 2000. The shared flow and the lookup of nearby enemies were partly there already.
- **Built:** the limit is 2000 instead of 300. Above 600, enemies take turns moving, and open ground is handled more cheaply. Debug mode sends up to 2000 at once.
- **Checked:** about 18 ms per physics step with 2000 mixed enemies and 12 ms with 1000, on a slow cloud machine; it was 39 ms before. **Not checked on a real PC with graphics.**
- **To judge:** how smooth it is on your PC. More than 2000 would need C# or C++.

![A swarm of several hundred natives at the wall](images/swarm.jpg)

### #22 Crowds that spill over
- **Recommendation:** worth it, if the preview stays true. So it follows from the size of the wave and each enemy's lane, not from who stands in the gap.
- **Built:** if more come than fit through a gap in time, a part of them takes the next best way, if that is at most half as long again. The preview shows both streams.
- **Checked:** on nine maps with two gaps, a crowd of 600 splits differently than one of 10 on most, and nobody gets stuck.
- **To judge:** if a wave is held up longer than expected, for example by units, it doesn't spill more because of that.

### #24 Height in combat
- **Built:** both suggestions. Cliffs stop direct shots both ways, and lobbed shots get over them. Natives that fight hand to hand hit 12% less hard per unit of height they climbed, so 30% per level.
- **Checked:** scripted; the range outline shows what cliffs cut off.

### #27 Fire
- **Answers to the open questions:** Bloats start it, and so do Scatter Towers with the Fire upgrade. Buildings of wood, units and natives all suffer from it. Forest doesn't grow back. Strong wind carries it over a gap of one cell, never more.
- **Built:** fire that follows materials, wind and rain, burns forests open for good and is held by rock, water and bare ground. Repairing a burning building puts it out sooner.
- **Checked:** on four maps every fire died out by itself, after 2 to 126 trees.
- **To judge:** natives don't avoid fire, because the preview couldn't show it.

![A forest on fire](images/fire.jpg)

### #11 Balance
- **Recommendation:** waves that grow faster, and less snowballing income.
- **Built:** waves follow rules with a growing amount of threat instead of a list. Each further Market pays less. The first abominations cost less organic material, because an army could hardly be paid for in the first waves.
- **Checked:** a simple scripted player built towers, an army or both, for whole runs. With the final numbers, on a skirmish:

  | The script builds | Outcome | Most natives at once | Buildings lost | Units left |
  |---|---|---|---|---|
  | Towers only | Won | 793 | 2 | - |
  | Towers and an army | Won | 825 | 9 | 11 of 58 or more |
  | An army and four towers | Won | 866 | 20 | 31 of 68 or more |

  The script builds no walls and never pauses, so a player who uses the maze should do better. On a world of the first ring the script also won, and lost 12 buildings. **On the last world, with only towers, it lost two of three runs** at a danger of 2.2, with up to 2000 natives on the map. In the third it beat the assault and held out, but a fault that is fixed now kept the run from ending. The danger there was lowered to about 2.0 after that and not played again, so it may still be too hard.
- **To judge:** everything. A script can tell whether a run can be won, not whether it is fun.

---

## Also changed
- **Controls like Warcraft 3**, at Evan's request after the first review. "Controls" in [DESIGN.md](../DESIGN.md) lists the keys, and so does the handbook.
- Working out the weather and the route preview no longer holds up the navmesh, which made the game stutter in long test runs.
- **A handbook inside the game**, after Evan's request during this work for hyperlinked documentation in modal windows, as in Stellaris. It has 106 articles that link to each other. Press F1 with the cursor on a button, or the ? at the top left. Articles about buildings, units and so on are made from their data files, so their numbers stay right.

![The handbook](images/handbook.jpg)

## Not tested
- How it looks and feels in play. There were only screenshots and scripted runs, without sound or a graphics card.
- Frame rate on a real PC.
- A whole campaign played by hand.
