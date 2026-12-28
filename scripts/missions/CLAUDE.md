# Missions

- **A mission** is a file in `resources/mission_data/` with a list of goals. All of them must be reached.
- **A new kind of goal** extends `MissionGoal`, holds its numbers, and gets what it measures from `Mission`. It says in words how far along it is, for the tracker.
- **Waiting must not pay**: where a mission doesn't end by itself, the waves go on and grow.
- Missions are offered by the kinds of world in `resources/world_types/`. Check that the world has what the mission asks for.
