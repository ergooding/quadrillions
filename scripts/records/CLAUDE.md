# Records of fights

`FightRecorder` writes down how the fights of every run went, for talking about them and balancing. The files are in `telemetry/fights` in Evan's folder, which git ignores.

## When Evan talks about a round

1. List the runs and their waves, and find the one that fits by time, map, wave or what was lost. Without a hint it is the last one. Say which one you took.

   ```bash
   "$GODOT" --headless --path . res://scenes/records.tscn -- last=5
   ```
2. Look at that wave: `run=<beginning of the name> wave=3 picture=map.png`. It prints the course in steps of ten seconds and draws the map: buildings yellow, lost ones red, ways of the natives orange, units light blue, kills white.
3. Compare what Evan felt with the numbers, and with other runs. One run says little, because maps, civilizations and builds differ. The record says which `version` of the game it was, and numbers may have changed since.

It can be read while the game runs. All until the last 30 seconds of play, or the last pause, is in it. To read it elsewhere, copy the `.gz` and `.json` of a run and add `folder=`.

## The files

`<time>.json` is the summary, with a "round" from the start of each wave to the next. `dealt` and `took` have `[damage, killed]` by who did it. "Wave 0" is before the first. `<time>.fights.gz` has a line of JSON each for (`zcat` reads it):

| Line | Has |
|---|---|
| the first | the run, what was already `known`, and the `version` (commit) |
| `map` | the ground as rows of letters: `ground` and `things` are places in `kinds` and `scenery` from "a", `heights` quarters of a level |
| `dealt`, `took`, `where` | hits since the last such line: attacker, victim, `[damage, killed]`. `where` repeats x, y, natives killed, damage to the player |
| `natives`, `units`, `home` | who is where. Natives by type, repeating x, y, how many. Units as number, type, x, y, health in percent. `home` is the health of the Town Hall |
| `walls` | in the same lines as `home`: the health of all walls that stand, in percent |
| `stock` | resources, every 15 seconds. `used` is how much of the supplies, and `thinking` how much of the `intelligence` |
| `event` | what was built, trained, lost, learned and so on, with the cells |

- The event `improved` has the `improvement` of a tower and its `level`. Buildings that stood at the start have their `levels`.
- `t` is seconds of play since the run began, without pauses. Coordinates are cells, but those of `natives` and `where` are squares of `square` cells.
- Fire has no owner, so `fire` is in both `dealt` and `took`, whoever lit it.
- Natives at home in a territory aren't in `natives`, only those who chase or come in a wave.
- Damage is what was really lost, after armor, and never more than was left.
- Natives that burst count as killed in the game but not here.

## Rules

- **It only watches.** Nothing in the game may depend on it.
- **It must stay small, and below its limits**: write only through `RecordFolder.make_room`, add up hits instead of listing them, and check the size after adding something.
- **Whatever hurts somebody must be reported.** Natives get hurt through `HordeManager.damage_unit` with the `KillCount` of whoever did it. Before a native hurts the player's side, set `HordeManager.attacker`.
- **An older record should still be readable.** Add keys, but don't change what one means.
- Only runs that the player starts are recorded. A test sets `FightRecorder.test_folder`.
