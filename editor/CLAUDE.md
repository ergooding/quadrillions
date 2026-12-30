# Unit editor

A web page for Evan, not a part of the game: every unit, building and crowd with its model, numbers and sounds, to be changed and commented on. How to use and update it is in [the unit-editor skill](../.claude/skills/unit-editor/SKILL.md).

| File | Does |
|---|---|
| `build.py` | puts the page together from the game's files, and says what to publish |
| `dump.gd`, `dump.tscn` | write down everything as a run of the game has it, so the page never guesses a number |
| `pack_models.mjs` | makes the models a third of their size |
| `index.html`, `style.css` | the page |
| `common.js` | what tabs share: saving, playing, the list at the top |
| `units.js`, `model.js` | the tabs Units and Feedback, and the model with the game's look |
| `sounds.js`, `stacker.js` | the tabs Sounds and Stacker, with `art/shaper/shape.js` and `art/stacker/stack.js`, which also make the game's files |
| `feedback.py` | prints what Evan said |
| `page.json`, `taken.json` | the link of the page and what is on it, and what of Evan's sounds is in the game since |

- **Nothing about a unit is written here.** A new unit, part or setting shows up by itself, with the comment in its script as the explanation. A nicer name for a setting goes in `LABELS` in `units.js`.
- **What Evan saved must keep loading.** Keep the names of the collections and their fields, or convert them.
- `model.js` follows `building.gdshader`. If the look of models changes there, change it here.
