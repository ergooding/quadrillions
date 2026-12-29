# The tutorial

The first world of a campaign, if the player ticks "New to TerrorTopia?". How it plays is under "The tutorial" in [DESIGN.md](../../DESIGN.md).

- **A step is a `TutorialStep`** in `resources/tutorial_data/standard.tres`: what the quartermaster says (`words`), what to do (`task`), how the game notices (`check`), and whose button blinks (`points_to`). A new step needs no code, unless it needs a new kind of check.
- **`words` are in [the voice](../help/CLAUDE.md#the-voice), and `task` is plain.** Whoever skips the words must still know what to do and with which keys. Keep each to a few lines, because the panel covers the map.
- **Keys are written out in `task`.** Whoever changes a `hotkey`, a page of the build menu or a control has to look here too.
- **A check looks at how things stand**, not at a click, so that whatever the player did early counts. A new kind extends `TutorialCheck` and gets what it needs from `Tutorial`.
- **The tutorial changes nothing about the run.** It never blocks or does anything for the player, and can be ended at any time. What makes the world easy is in its data files: `novitiate.tres` in `world_types/` and `map_data/`, `gentle.tres` in `wave_data/`.
- **The world must provide what the steps ask for.** The amounts at the start pay for the steps in their order, with what is gathered meanwhile. Play it through after changing a cost, a step or the map.
- **A `MissionData` has the tutorial**, and `RunSetup.is_lesson` says whether it is shown. `Campaign.is_lesson` decides that.
- Saved games name the step by its `id`, so don't rename one.
