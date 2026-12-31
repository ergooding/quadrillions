# The tutorial

The first world of a campaign, if the player ticks "New to TerrorTopia?". How it plays is under "The tutorial" in [DESIGN.md](../../DESIGN.md).

- **A step is a `TutorialStep`** in `resources/tutorial_data/standard.tres`: the task in a few words (`title`), how to do it (`detail`), what the quartermaster says (`lines`), how the game notices (`check`), and where the arrow leads (`points_to`). A new step needs no code, unless it needs a new kind of check.
- **It shows in three places.** `Tutorial.task` makes a `PlayerTask` of the step for `HUD.task`: the title over the map, the arrow, and the details in the box of the mission. The lines go to the [comms](../comms/CLAUDE.md).
- **`title` and `detail` are plain, and `lines` are in the voice**, see [Comms lines](../help/CLAUDE.md#comms-lines). Whoever misses the lines must still know what to do and with which keys. A title has up to about 32 letters.
- **Keys are written out in `detail`.** Whoever changes a `hotkey`, a page of the build menu or a control has to look here too.
- **A check looks at how things stand**, not at a click, so that whatever the player did early counts. `TechCheck` is for research, `ImprovementCheck` for upgrades of a building. A new kind extends `TutorialCheck` and gets what it needs from `Tutorial`. If the player's part is over before the check is, such as while something is being built, `is_underway` takes the arrow away.
- **The tutorial changes nothing about the run.** It never blocks or does anything for the player, and can be ended at any time. What makes the world easy is in its data files: `novitiate.tres` in `world_types/` and `map_data/`, `gentle.tres` in `wave_data/`.
- **The world must provide what the steps ask for.** The amounts at the start pay for the steps in their order, with what is gathered meanwhile. Play it through after changing a cost, a step or the map.
- **A `MissionData` has the tutorial**, and `RunSetup.is_lesson` says whether it is shown. `Campaign.is_lesson` decides that.
- Saved games name the step by its `id`, so don't rename one.
