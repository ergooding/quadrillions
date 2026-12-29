# Roadmap

Where the game stands and what is left, as of 2026-12-29. What is planned in detail is in the [issues](https://github.com/ergooding/quadrillions/issues), what it looked like along the way in the [video record](docs/progress/README.md), and how it plays in [DESIGN.md](DESIGN.md).

The game can be played from the menu to the end of a campaign. Most of it was built within a week, much of it by agents without anybody to ask, and most of the testing was scripted. So what is missing most is play: whether it is balanced, readable and fun.

## What is in the game

| Part | State |
|---|---|
| **The maze**: walls as lines and circles, towers, a preview of the enemies' ways, planning while paused | In, and the core of the game |
| **Swarms**: up to 2000 at once, three civilizations with seven roles each | In. Speed was only measured in the cloud, without a graphics card |
| **The player's side**: 14 kinds of units for armies, the Juggernaut, armies, upgrades for everything | In |
| **Economy**: five resources, gathering, deposits that run out, upkeep | In. Income still needs balancing |
| **Research and government** | In. Awaits Evan's review |
| **Maps**: generated from layers, with height, weather and fire | In. A larger map is wanted ([#44](https://github.com/ergooding/quadrillions/issues/44)) |
| **Game modes**: Waves, Exploration with fog of war, a campaign of thirteen worlds, debug mode | In. The length and difficulty of a campaign are untested |
| **Saved games, settings, handbook** | In |
| **Look**: models for all units and buildings, the comic look, the drone feed, animations | A first version of everything, which Evan is going through |
| **Interface** | Rebuilt on 2026-12-28 and 29 to leave room for the map, with a layout for ultrawide screens. Guiding players toward better ways to play is open ([#43](https://github.com/ergooding/quadrillions/issues/43)) |
| **Sound** | None yet |
| **A download** | None yet. The game runs from the source |

## What comes next

Nothing here is promised, and the order isn't decided.

1. **Balance** ([#11](https://github.com/ergooding/quadrillions/issues/11)): a first pass made towers far stronger than units and waves further apart. Every fight is recorded now, so the numbers can follow from real runs.
2. **Review what was built without Evan**: the issues labeled [awaits review](https://github.com/ergooding/quadrillions/issues?q=is%3Aopen+label%3A%22awaits+review%22) are in the game, with choices nobody has confirmed.
3. **A larger map** ([#44](https://github.com/ergooding/quadrillions/issues/44)).
4. **The crash when the game closes** ([#47](https://github.com/ergooding/quadrillions/issues/47)). Nothing is lost by it.

## The first plan

The milestones from before 2026-12-22, for the record: a vertical slice (done), economy depth, more kinds of enemies, multiple maps, an art and feel pass (all with a first version done), and a commercial pass with a license audit and a choice of platforms, if it comes to that (not started).
