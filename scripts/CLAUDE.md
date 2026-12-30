# Rules for all scripts

Each folder here has a `CLAUDE.md` of its own where it needs one. For what is built out of parts, start with [abilities](abilities/CLAUDE.md).

- **Data, rules and display are separate.** Data files hold settings, systems (nodes made by `main.gd`) do the work, and the HUD only shows state and asks for things.
- **Adding a system:** make it in a `_build_...` function of `main.gd` and set what it needs before `add_child`. `main.gd` keeps running while the game is paused, and so does everything under it, so give a system that simulates something `PROCESS_MODE_PAUSABLE`. Orders must still work while paused.
- **A run can be saved.** What a system keeps about it goes in its `save` and `restore`, see [saves](saves/CLAUDE.md).
- **Settings are shared.** One data file serves everything of its type. Never write to it during play. Keep what changes in the system, or in an object per thing such as `Weapon`, `Mover` or `PlayerUnit`.
- **Positions are flat.** Work everything out with `y = 0`. Add height only when drawing (`Terrain.lift`), or ask for it with `Terrain.ground_height`.
- **Swarms are data, not nodes.** Units and enemies are plain objects drawn by one `PoseModel` per type. Don't add a node per unit.
- **The camera swings a little after it moved, and after a big explosion** (`CameraSway`). Ask the camera itself for rays and places on screen, as everything does, and that stays right. Between the screen and the camera comes the bent glass of the drone feed, so go through [`TubeGlass`](settings/CLAUDE.md).
- **Autoloads outlive a run.** Change scenes only through `GameRun`. An autoload that keeps something about a run must clear it: `Economy`, `BuildGrid` and `NavManager` in `reset`, `Terrain` in `begin`.
- **Style:** static types everywhere, `##` comments that say what a class is for and who uses it, and names a player would recognize.
