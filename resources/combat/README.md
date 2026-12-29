# Combat tables

The numbers that decide fights, side by side. Open a table in Excel or any text editor, change a number, save it as CSV again, and start a new run. The game doesn't have to be closed for that, but a run that is going on keeps its numbers.

| Table | One row is |
|---|---|
| [units.csv](units.csv) | a unit the player trains |
| [buildings.csv](buildings.csv) | a building of the player, or one level of it: towers, walls, Juggernauts and the rest |
| [natives.csv](natives.csv) | a native. The three civilizations have the same seven roles |
| [native_buildings.csv](native_buildings.csv) | a building of the natives |

If something is wrong in a table, a run says so in red above the console when it starts, with the row and the column. That number then doesn't count.

## Columns

Distances are in cells, times in seconds. **An empty cell means that it doesn't have that.** Only the armor of something that has none can simply be filled in. For the rest it needs the part in its data file first, such as an attack.

| Column | Meaning |
|---|---|
| `type` | The name of its data file. Don't change it |
| `health` | Of the whole squad, for units with `members`. No unit gets more than 95% of a wall, whatever is set here |
| `members` | How many a squad has. Each of them attacks |
| `armor` | Taken off every hit, but never more than 80% of the hit. Many light hits suffer more from it than a few heavy ones |
| `damage`, `interval`, `range` | Damage of one hit, time between two, and how far it reaches. For a squad, that is for each member |
| `least_range` | It can't hit anything closer than this |
| `blast_radius` | Everybody this close to what was hit takes the same damage |
| `throw_radius` | How far the explosion throws people. That is also how large it looks, and doesn't hurt anybody |
| `armor_pierced` | The share of armor that it ignores, from 0 to 1 |
| `against_buildings` | How many times its damage it does to buildings of the natives |
| `close_...` | Its second attack, for what is right beside it (Strider) |
| `burst_...` | What happens when it blows up |
| `stomp_...` | Stamping on natives around it |
| `heal_...` | Health it gives to everybody of its side in the radius, every interval |
| `shield_share`, `shield_radius` | The share of direct shots that it keeps off those near it, from 0 to 1 |
| `speed` | Cells per second |

There are no damage types. What a hit takes off depends only on its damage and the armor.

## Not in the tables

- Upgrades, which multiply these numbers or add to them: `improvement_data/` for towers, `unit_upgrades/` for units, and `tech_data/` for research.
- Fire (`fire_data/`), and how many natives come (`wave_data/`).
- What is special about one type, such as the charge of the Knight, in its data file.
- Prices, in the data files too.
