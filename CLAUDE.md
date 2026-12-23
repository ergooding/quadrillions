# Quadrillions

An RTS in Godot 4.3 (GDScript) about surviving large swarms, with a pause for planning. Where the player builds is the maze the enemies run through.

These are Evan's rules for everyone who works on this project, agents included. What Evan says in the conversation wins over this file. If it changes a rule, update this file in the same push.

## Read before you change anything

- [DECISIONS.md](DECISIONS.md): what was decided and why. Always read the entries about the part you are changing.
- [DESIGN.md](DESIGN.md): how the game works for the player.
- [TECH.md](TECH.md): how the code is built, and what must stay in sync.
- [Issues](https://github.com/ergooding/quadrillions/issues): what is open or in progress. Check for one about your task (`gh issue list`).

The `PHASE*_NOTES.md` files are history from the first prototype. Don't rely on them.

## Decisions

- Don't go against an entry in `DECISIONS.md` on your own. If your task conflicts with one, say so and ask Evan.
- Entries marked **Unconfirmed** are an agent's picks. They can change, but tell Evan when you change one.
- For a new system or a change to a core mechanic, first share a short design with its trade-offs and a recommendation, and wait for Evan's answer before writing code. Clear, specific requests can be built right away.
- Never present your own pick as Evan's decision. Mark it **Unconfirmed**, and leave out a reason nobody gave.

## Building things

- **Use shared parts.** What a thing can do is a list of `Ability` parts in its data file (`.tres` in `resources/`). For something new, add a part or a data file, not a special case. Ask for a part with `AttackAbility.of(data)`, and don't check a type's id. A few old id checks remain; don't add more.
- **The preview must stay true.** What planning shows comes from the same code that decides what happens. Enemy movement belongs in `FlowField.step`.
- **Pausing never blocks planning.** The player can still build, give orders and move the camera.
- **Numbers go in data files**, not in scripts.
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
3. `DESIGN.md` and `TECH.md` match what you changed.
4. The issue is up to date: labeled `in progress` while you work, closed when all of it is in `main`, or commented with what is left. New ideas have their own issue.
