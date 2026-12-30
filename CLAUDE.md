# TerrorTopia

An RTS in Godot 4.3 (GDScript) about surviving large swarms, with a pause for planning. Where the player builds is the maze the enemies run through.

These are Evan's rules for everyone who works on this project, agents included. What Evan says in the conversation wins over this file. If it changes a rule, update this file in the same push.

## Read before you change anything

- [DECISIONS.md](DECISIONS.md): what was decided and why. Always read the entries about the part you are changing.
- [DESIGN.md](DESIGN.md): how the game works for the player.
- [TECH.md](TECH.md): how the code is built, and what must stay in sync.
- [ROADMAP.md](ROADMAP.md): what is in the game, how far along it is and what is left. Update its date and lines when a part changes state.
- [Issues](https://github.com/ergooding/quadrillions/issues): what is open or in progress. Check for one about your task (`gh issue list`).

- **The `CLAUDE.md` next to the files you change**, see below.

The `PHASE*_NOTES.md` files are history from the first prototype. Don't rely on them.

## Decisions

- Don't go against an entry in `DECISIONS.md` on your own. If your task conflicts with one, say so and ask Evan.
- Entries marked **Unconfirmed** are an agent's picks. They can change, but tell Evan when you change one.
- **A request becomes an issue, not work,** unless Evan says that it should be done now.
- When Evan wants it built: for a new system or a change to a core mechanic, first share a short design with its trade-offs and a recommendation, and wait for Evan's answer before writing code. Clear, specific requests can be built right away.
- Never present your own pick as Evan's decision. Mark it **Unconfirmed**, and leave out a reason nobody gave.

## Rules live next to the files

This file has the rules for everything. How to apply them to units, buildings and so on is in a `CLAUDE.md` in the folder it is about. **Before you change or add a file, read the `CLAUDE.md` in its folder and in the folders above it.** They don't always load by themselves, for example when you only add a file.

| You work on | Read |
|---|---|
| Any script | [scripts](scripts/CLAUDE.md) |
| What things can do: attack, move, train and so on | [scripts/abilities](scripts/abilities/CLAUDE.md), the building blocks |
| The player's units, training, forestry | [scripts/units](scripts/units/CLAUDE.md) |
| Buildings, placing, construction, upgrades, undo | [scripts/buildings](scripts/buildings/CLAUDE.md) |
| Enemies, waves, native buildings and territories, the route preview | [scripts/hordes](scripts/hordes/CLAUDE.md) |
| How enemies and units find their way, elevators | [scripts/navigation](scripts/navigation/CLAUDE.md) |
| Anything in C++, or its libraries | [native](native/CLAUDE.md) |
| Fog of war, what the player sees | [scripts/vision](scripts/vision/CLAUDE.md) |
| Map generation, terrain, trees and rocks | [scripts/map](scripts/map/CLAUDE.md) |
| Resources and costs | [scripts/economy](scripts/economy/CLAUDE.md) |
| Fire | [scripts/fire](scripts/fire/CLAUDE.md) |
| Research, government and bonuses | [scripts/progress](scripts/progress/CLAUDE.md) |
| Missions, their goals and the game modes | [scripts/missions](scripts/missions/CLAUDE.md) |
| The campaign, worlds and orbit | [scripts/campaign](scripts/campaign/CLAUDE.md) |
| The tutorial | [scripts/tutorial](scripts/tutorial/CLAUDE.md) |
| Somebody talking to the player | [scripts/comms](scripts/comms/CLAUDE.md) |
| The in-game handbook, and any text for players | [scripts/help](scripts/help/CLAUDE.md) |
| Models of buildings and units | [art](art/CLAUDE.md) |
| What things are made of: how a material looks, burns and sounds | [resources/materials](resources/materials/CLAUDE.md), the style guide |
| Saving and loading a run, or anything new that a run keeps | [scripts/saves](scripts/saves/CLAUDE.md) |
| Settings and the drone feed | [scripts/settings](scripts/settings/CLAUDE.md) |
| Looking for updates and installing them | [scripts/updates](scripts/updates/CLAUDE.md) |
| Sound | [scripts/sound](scripts/sound/CLAUDE.md) |
| Speed, and what takes the time of a frame | [scripts/telemetry](scripts/telemetry/CLAUDE.md) |
| Records of fights, and reading them to balance the game | [scripts/records](scripts/records/CLAUDE.md) |
| Weather | [scripts/weather](scripts/weather/CLAUDE.md) |
| Interface, icons, keys | [scripts/ui](scripts/ui/CLAUDE.md) |
| The unit editor, the web page where Evan comments on everything | [editor](editor/CLAUDE.md) |
| Data files (`.tres`) | [resources](resources/CLAUDE.md) |

- A rule about one area goes in that area's file. Only what applies everywhere goes here.
- Say each rule once and link to it. The reasons are in `DECISIONS.md`.
- A new folder with rules of its own gets a `CLAUDE.md` and a line in this table.

## Building things

- **Use shared parts.** Everything in the game is put together from the same building blocks, listed in data files. For something new, add a part or a data file, not a special case for one type.
- **The preview must stay true.** What planning shows comes from the same code that decides what happens.
- **Pausing never blocks planning.** The player can still build, give orders and move the camera.
- **Numbers go in data files**, not in scripts.
- **Stories and other flavor text have one voice**, that of a devout, overworked quartermaster. Read [The voice](scripts/help/CLAUDE.md#the-voice) before you write any text for players.
- **Only original art.** Nothing is copied from other games.

## Git

- Work goes into `main` and is pushed to GitHub. No feature branches or pull requests unless Evan asks.
- Evan plays from `C:\code\billions-clone`, and several agents work at once. Work in a worktree of your own:

  ```bash
  git worktree add --detach .claude/worktrees/<task> origin/main
  ```

- Plain `git fetch` and `git push` can hang on Evan's PC. Use GitHub's sign-in for both:

  ```bash
  git -c credential.helper= -c credential.helper='!gh auth git-credential' fetch origin main
  git -c credential.helper= -c credential.helper='!gh auth git-credential' push origin HEAD:main
  ```

- Fetch right before you push, and bring in what others pushed. Keep their changes when you resolve conflicts, and test again. Never force-push `main`.
- After pushing, update Evan's folder with `git merge --ff-only origin/main`, but only if the game isn't running. A Godot process without `--headless` may be Evan's game: never stop it or change files under it. If it is running, tell Evan to restart the game after an update.
- Remove your worktree when you are done.

## Testing

Godot is only in the main folder, not in worktrees. From your worktree, in Git Bash:

```bash
GODOT=/c/code/billions-clone/tools/godot/Godot_v4.3-stable_win64_console.exe
"$GODOT" --headless --path . --import    # first, and after adding scripts
"$GODOT" --headless --fixed-fps 60 --path . --quit-after 600 res://scenes/main.tscn
```

- Look for `SCRIPT ERROR` in the output: Godot can exit with 0 anyway. `Parameter "m" is null` errors are harmless in headless runs.
- That only shows that the game loads. Also test what you changed, with a scripted scene that you don't commit.
- Tell Evan what you tested and what you didn't, such as how it looks or feels.

## Before you push

1. The game loads without script errors, and your change is tested.
2. `DECISIONS.md` has an entry for each choice Evan made, with your own picks marked **Unconfirmed**. An entry it replaces says so.
3. `DESIGN.md`, `TECH.md` and the `CLAUDE.md` of each folder you touched match what you changed.
4. If the game looks or plays visibly different, it gets a clip in the [video record](docs/progress/README.md#adding-a-clip), at most one a day. This comes after the push.
5. The issue is up to date: labeled `in progress` while you work, and closed when what it asks for is in `main`. What is left for the future moves to an issue of its own, and so do new ideas.
