# The in-game handbook

The model is Stellaris: articles that link to each other, in a window over the game. How it plays is under "The handbook" in [DESIGN.md](../../DESIGN.md).

- **A new type needs nothing here.** `Handbook` makes an article for every data file in its `FOLDERS`. A new folder of types gets a line there, and a part of `HandbookTexts.create`.
- **A new [part](../abilities/CLAUDE.md)** of buildings, units or natives gets a line in `HandbookTexts._numbers`.
- **A new unit or native gets a story**, `story` in its data file, which is only told here. Two to four sentences that say who they are and fit how they move. The cult is cheerful about gross things. Natives are people with jobs, homes and neighbors, whom one can feel for, never savages.
- **A new rule** gets a written article in `resources/handbook/`, or a place in one that is there. Say what it means for the player, keep it short, and leave out numbers that are in data files.
- **Links make themselves.** List other words for an article in `words`, exactly as written, plurals included. Avoid words that also mean something else.
- **Names must be unique** over all types and articles, because they are what links go by.
- When something can surprise the player, point to its article with `HUD.suggest`, which tells it once per run.
