# Missions

- **A mission** is a file in `resources/mission_data/` with a list of goals. All of them must be reached.
- **Its `mode`** is a `GameMode` (`resources/game_modes/`): whether there is fog, and whether waves wait for the first contact. Ask for those settings, never for which mode it is.
- **A new kind of goal** extends `MissionGoal`, holds its numbers, and gets what it measures from `Mission`. It says in words how far along it is, for the tracker.
- **In Exploration, destroying every settlement always wins**, by Evan's decision. That is `always_wins` of the mode. The goals of a mission are another way.
- **Don't delete a mission that was offered**, or runs saved with it can't be loaded. Set `is_retired`, and take it out of the kinds of world.
- **Waiting must not pay**: where a mission doesn't end by itself, the waves go on and grow. In Exploration nothing comes before the first contact, however long that takes, but the waves are stronger for it (`WaveSchedule.wait_per_wave`), both by Evan's decision.
- **Every mission must stay winnable when the player destroys all settlements**, because then no more waves come.
- **Peace must not make it easy:** a mission in Exploration has to make the player meet the natives.
- Missions are offered by the kinds of world in `resources/world_types/`, and those for defending by `uprisings` in `resources/campaign_data/`. Check that the world has what the mission asks for.
