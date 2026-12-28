# Research, government and bonuses

- **`Progress` is the only place to ask** what is unlocked (`knows`, or `problem` for why something is not) and how strong something is (`factor`). It is an autoload, and `GameRun` resets it.
- **A new bonus** is a `StatBonus` in a data file. For a number that can't change yet, add it to `StatBonus.Stat` and `NAMES`, and have the system that uses it ask `Progress.factor`. Don't write to the data of buildings or units.
- **A technology** is a file in `resources/tech_data/` and a line in `tree.tres`. What it unlocks names it in `needs_tech`. Each branch fits on one page of the HUD and ends in a project. A few technologies that belong to another building get a tree of their own without pages (`has_pages`), like `masonry.tres` of the Stone Cutter.
- **Upgrades of units** are technologies too (`UnitUpgradeData`), in `resources/unit_upgrades/`. See [the units](../units/CLAUDE.md).
- **A decree** is a file in `resources/decree_data/`, listed in the `GovernAbility` of every level of the Town Hall. A policy must take something as well as give something. Its letter must differ from those of all other decrees, because they share one window, and its effects must fit on a card (`DecreeCard` warns if they don't).
- Orders can be given while paused, but research and cooldowns wait.
- When something can't be ordered, `problem` says why, in words for the player.
