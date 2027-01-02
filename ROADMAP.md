# Roadmap

Where the game stands and what is left, as of 2027-01-02. What is planned in detail is in the [issues](https://github.com/ergooding/quadrillions/issues), what it looked like along the way in the [video record](docs/progress/README.md), and how it plays in [DESIGN.md](DESIGN.md).

The game can be played from the menu to the end of a campaign. Most of it was built within a week, much of it by agents without anybody to ask, and most of the testing was scripted. So what is missing most is play: whether it is balanced, readable and fun.

## What is in the game

| Part | State |
|---|---|
| **The maze**: walls as lines and circles that can be lowered after a research, towers, a preview of the enemies' ways, planning while paused | In, and the core of the game |
| **Swarms**: up to 5000 at once, three civilizations with eleven roles each, from runners to giants | In. A siege by 3000 ran at full speed on a gaming PC in a test without a window, and one by 5000 now costs less than that did; Evan hasn't played one that large yet |
| **The player's side**: eight kinds of units for armies in sizes up to a tower's worth, the Juggernaut up to ten towers', armies, upgrades for everything | In. Eight more kinds are set aside until each has a job. Who beats whom is a table that a script has fought through, and nobody has played it yet |
| **Damage and armor**: six physical types of damage, three kinds of armor | In, only tested by scripts. Towers and wall spikes can have fire, cold, lightning or poison since 2026-12-31. Units can't yet. The Gazer, a fourth tower against crowds in light armor, is in since the same day |
| **Economy**: six resources, two of them limits on units and towers, gathering, deposits that run out, upkeep | In. Income still needs balancing ([#48](https://github.com/ergooding/quadrillions/issues/48)) |
| **Research and government** | In |
| **Maps**: generated from layers, with height, weather and fire | In. A larger map is wanted ([#44](https://github.com/ergooding/quadrillions/issues/44)) |
| **Game modes**: Waves, Exploration with fog of war, a campaign of thirteen worlds on three difficulties, debug mode | In. The length and difficulty of a campaign are untested ([#48](https://github.com/ergooding/quadrillions/issues/48)) |
| **Doctrines**: 28 strange rules, four of them synergies of elements, and 24 small modifiers that make every campaign a build of its own | In since 2026-12-31, each only tested by scripts. How strong they are together needs playing |
| **Tutorial**: a first world with the quartermaster explaining the game | In. Only played by a script so far |
| **Saved games, settings, handbook** | In |
| **Updates** | The downloaded game finds and installs newer versions by itself, from the first release after 0.3.0 on |
| **Look**: models for all units and buildings, made of metal, wood, cloth and clay, the comic look, the drone feed, animations, dramatic deaths, fluids that spray and pool, giants that fall apart | A first version of everything, which Evan is going through |
| **Interface** | Rebuilt on 2026-12-28 and 29 to leave room for the map, with a layout for ultrawide screens. Guiding players toward better ways to play is open ([#43](https://github.com/ergooding/quadrillions/issues/43)) |
| **Sound** | A second version with stand-in sounds, quieter about the drone and different for each kind of unit after what Evan said about the first ([#51](https://github.com/ergooding/quadrillions/issues/51)). Guns and marches are stacked from what happens in them, and units follow with the materials ([#77](https://github.com/ergooding/quadrillions/issues/77)). Three pieces of music that follow the fight, and three for the menu. Nothing for the interface or weather |
| **A download** | [For Windows](https://ergooding.github.io/quadrillions/), 0.8.0 at the moment, with a landing page. Not signed, and not yet tried on many computers |

## What comes next

Nothing here is promised, and the order isn't decided.

1. **Balance from played runs** ([#48](https://github.com/ergooding/quadrillions/issues/48)): everything has a size measured in Gun Towers now, and costs, waves and unlocks follow it, but nobody has played it yet. Every fight is recorded now, so the numbers can follow from real runs. The combat numbers are in [tables](resources/combat/README.md).
2. **A larger scale**, an idea of Evan's in steps that each need the one before: measuring the largest swarms on a real PC ([#49](https://github.com/ergooding/quadrillions/issues/49)), more enemies ([#56](https://github.com/ergooding/quadrillions/issues/56)), larger bases ([#57](https://github.com/ergooding/quadrillions/issues/57)), a larger map ([#44](https://github.com/ergooding/quadrillions/issues/44)) and flying drones to survey it ([#58](https://github.com/ergooding/quadrillions/issues/58)).
3. **An interface that leads to better ways to play** ([#43](https://github.com/ergooding/quadrillions/issues/43)).
4. **Held worlds**: whether they keep running while the player is away ([#50](https://github.com/ergooding/quadrillions/issues/50)).
5. **Better sounds**, once the mix is right ([#51](https://github.com/ergooding/quadrillions/issues/51)).
6. **The crash when the game closes** ([#47](https://github.com/ergooding/quadrillions/issues/47)). Nothing is lost by it.

## The first plan

The milestones from before 2026-12-22, for the record: a vertical slice (done), economy depth, more kinds of enemies, multiple maps, an art and feel pass (all with a first version done), and a commercial pass with a license audit and a choice of platforms, if it comes to that (not started).
