# Research, government and bonuses

- **`Progress` is the only place to ask** what is unlocked (`knows`, or `problem` for why something is not) and how strong something is (`factor`). It is an autoload, and `GameRun` resets it.
- **Nothing may skip a step of the ramp**, by Evan's decision: no technology, decree, doctrine, infrastructure or find gives something that the player would have to unlock first, or ends a world early. The one exception is a technology that the campaign has kept, one for each expedition won and in the order of the tree (`bring`). Making a step quicker or cheaper is fine, if it is small.
- **A new bonus** is a `StatBonus` in a data file. For a number that can't change yet, add it to `StatBonus.Stat` and `NAMES`, and have the system that uses it ask `Progress.factor`. Don't write to the data of buildings or units.
- **A technology** is a file in `resources/tech_data/` and a line in the tree of the building that researches it: `flesh_tree.tres` (Laboratory), `ballistics_tree.tres` (Chapel of Trajectories) or `engineering_tree.tres` (Masons' Cloister). What it unlocks names it in `needs_tech`. Each branch fits on one page of the HUD. With more than one branch in a tree, or more technologies than fit beside the other buttons, each gets a page.
- **Every technology needs `remarks`**, six lines or more (the more, the better) of which the quartermaster says one when it is known, after "... is known." Each fits this very technology, has up to about 80 letters, and follows [Comms lines](../help/CLAUDE.md#comms-lines).
- **Upgrades of units** are technologies too (`UnitUpgradeData`), in `resources/unit_upgrades/`. See [the units](../units/CLAUDE.md).
- **A decree** is a file in `resources/decree_data/`, listed in the `GovernAbility` of every level of the Town Hall. A policy must take something as well as give something, and both are small: gains of 5 to 10%, losses of 4 to 5%. Only the gains grow, in steps, so judge a new one at its full strength too: three times the gain.
- **A doctrine is not a bonus but a strange rule**, by Evan's decision: it changes how one tower, wall, unit or resource works, in a way one builds around. What sets it off must be common in play, and it must still matter late in a world, when resources pile up. See [the campaign](../campaign/CLAUDE.md) for how to add one.
- **Small bonuses must not get lost in rounding.** Where a number becomes whole, save up the rest for the next time.
- **Ask for the bonuses of a policy with `bonuses_at(step_of(decree))`**, not with `bonuses`, which is only its first step.
- **All decrees share one window.** The letter of each must differ from the others, and its effects must fit on a card (`DecreeCard` warns if they don't).
- Orders can be given while paused, but research and cooldowns wait.
- When something can't be ordered, `problem` says why, in words for the player.
