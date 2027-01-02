# Combat tables

The numbers that decide fights, side by side. Open a table in Excel or any text editor, change a number, save it as CSV again, and start a new run. The game doesn't have to be closed for that, but a run that is going on keeps its numbers.

| Table | One row is |
|---|---|
| [sizes.csv](sizes.csv) | a size: what it is worth in Gun Towers, its kind of armor, whether it breaks walls alone, its `fluids`, `shares` if it isn't the one of its armor, and for locals how many cells wide a gap must be (`needs_gap`) and how wide they like it (`likes_gap`) |
| [jobs.csv](jobs.csv) | a job, which goes on top of a size |
| [armor.csv](armor.csv) | a kind of armor, with what it takes off each type of damage, and the cells it closes |
| [units.csv](units.csv) | a unit the player trains |
| [buildings.csv](buildings.csv) | a building of the player, or one level of it: towers, walls, Juggernauts and the rest |
| [natives.csv](natives.csv) | a native. The three civilizations have the same eleven roles |
| [native_buildings.csv](native_buildings.csv) | a building of the natives |
| [matches.csv](matches.csv) | a native, with how a fight against each unit ends. It is measured and not set: see below |

If something is wrong in a table, a run says so in red above the console when it starts, with the row and the column. That number then doesn't count.

## How health and damage are worked out

The Gun Tower without upgrades is the measure for damage per second, and a wall for how long something stands. Both are in `buildings.csv`. For a type with a `size` and a `job`, an empty `health` or `damage` is worked out:

- **Health** is its worth × the damage per second of a tower × `siege_time`. So a tower takes that long to kill as many as are worth one tower.
- **Damage** is such that as many as are worth one tower take `siege_time` seconds to bring a wall down, with what the armor of buildings does to their type of damage counted in, times the `damage_share` of the job.

So `siege_time` is the dial between tough and slow (300) and frail and quick (60). To give one type its own number, fill in the cell. A whole size or job is changed in its own table.

| Column of `jobs.csv` | Meaning |
|---|---|
| `siege_time` | Seconds that a group worth one tower takes to bring down a wall |
| `damage_share` | 0.5 for those who hit many at once |
| `breaks_walls` | `yes` if one alone can break a wall |
| `heavier` | So many kinds of armor heavier than its size says |

In `armor.csv` and in the `against_...` columns, 25 means a quarter less damage and -25 a quarter more. `closes` is how many cells wide somebody blocks the way, and `holds` how many locals fight it at a time. Both only count for units that have no `BlockAbility` in their file. `shares` is how many units or locals who stand together fill a spot, so that nobody else stands there; 0 leaves that out.

## Columns

Distances are in cells, times in seconds. **An empty cell means that it doesn't have that.** An empty `health` or `damage` of a type with a size is worked out, see above. For the rest it needs the part in its data file first, such as an attack.

| Column | Meaning |
|---|---|
| `type` | The name of its data file. Don't change it |
| `size`, `job` | Rows of `sizes.csv` and `jobs.csv`. Without a size, `health` and `damage` must be filled in |
| `role` | What it does in a fight: `shock`, `line`, `shooter`, `siege` or `swarm`. Empty takes no part in that |
| `to_swarm`, `to_shock`, `to_line`, `to_shooters`, `to_siege` | How many times its damage its attack does to those with that role, before armor. Empty is 1. Only between units and natives: never against buildings, and not for a burst, a stomp or the second attack up close |
| `to_large` | The same for whoever is worth a tower or more, on top of its role |
| `health` | Of the whole squad, for units with `members`. No unit gets more than 95% of a wall, whatever is set here |
| `members` | How many a squad has. Each of them attacks |
| `armor_type` | `light`, `medium`, `heavy` or `building`, if it isn't the one of its size |
| `against_...` | What its armor takes off this type of damage, if it isn't what its kind does. Never more than 80% in all |
| `damage_type` | `generic`, `piercing`, `explosive`, `slash`, `pierce` or `crush`, or two with a plus, such as `crush+slash`, which do half of the damage each. `close_type`, `burst_type` and `stomp_type` are the same for those |
| `damage`, `interval`, `range` | Damage of one hit, time between two, and how far it reaches. For a squad, that is for each member |
| `full_range` | It does all of its damage up to this close, and less and less beyond. Empty is the same everywhere |
| `far_share` | The share of its damage that is left at the end of its range, from 0 to 1 |
| `accuracy`, `far_accuracy` | The chance that a shot hits, from 0 to 1: up to `full_range`, and at the end of its range. In between it falls off evenly, like the damage. With a `blast_radius`, everybody in the blast has that chance by themselves. Otherwise a miss hits somebody else within a cell of the target, if anybody is there. Only in `buildings.csv`, for towers, as is the next one. Empty is 1 |
| `strays` | For shells in a high arc: they come down anywhere within so many cells of the target. Empty is right on it |
| `least_range` | It can't hit anything closer than this |
| `goes_through` | Its shot goes on through those in line behind its target, and this share of its damage is left each time, from 0 to 1. With 0.5 the second takes 50% and the third 25%. Empty stops at the target. Only for towers |
| `targets` | How many it hits at once, each with its whole damage. Only in `buildings.csv`, as are the next seven, and `goes_through`. Empty is 1 |
| `cone` | All that it hits at once is within so many degrees, half of them on each side of its target. Empty is all around |
| `rounds`, `reload` | It fires so many times, `interval` apart, and then loads for so many seconds. Empty never has to |
| `to_medium`, `to_heavy` | How many times its damage it does to natives with this armor, before the armor takes off its share. Empty is 1 |
| `near_to_medium`, `near_to_heavy` | The same, but only for those within `full_range`, so it needs that and `far_share` |
| `blast_radius` | Everybody this close to what was hit takes the same damage, unless the next two say otherwise |
| `blast_edge` | The share of the damage that is left at the edge of the blast, from 0 to 1. Empty is 1, the same everywhere. Only in `buildings.csv`, as is the next one |
| `blast_spent` | The share of its force that a blast loses with everybody it hits, from the middle outwards, from 0 to 1. With 0.3 the second takes 70%, the third 49% and so on. Empty is 0 |
| `throw_radius` | How far the explosion throws people. That is also how large it looks, and doesn't hurt anybody |
| `against_buildings` | How many times its damage it does to buildings of the natives |
| `close_...` | Its second attack, for what is right beside it (Strider) |
| `burst_...` | What happens when it blows up |
| `stomp_...` | Stamping on natives around it |
| `heal_...` | Health it gives to everybody of its side in the radius, every interval |
| `shield_share`, `shield_radius` | The share of direct shots that it keeps off those near it, from 0 to 1 |
| `speed` | Cells per second |
| `fluids` | How much comes out of it when it is hurt and dies, from 1 for a small one to 10 for a huge one. For a squad, that is for each member. Empty is that of its size, and for buildings that don't walk nothing. Only a look |

## Who beats whom

`matches.csv` has how a fight between equals ends: 2 is a unit that wins with more than 70% of its health left, 1 one that wins clearly, 0 even, and -1 and -2 the same for the native. Equal means the same worth in Gun Towers, and at least a fifth of one on each side. Nothing in the game reads or shows it, it is for balancing. **Whoever changes health, damage, speed or a `to_...` of a unit or native measures its row or column again**.

The numbers in `to_...` were found by a script that fights every pair on flat ground and turns them until the fights end as the table of 2027-01-01 wants it. Some are large, because they also make up for armor and for the time it takes to get close. They say less than `matches.csv` does.

## Not in the tables

- Upgrades, which multiply these numbers or add to them: `improvement_data/` for towers, `unit_upgrades/` for units, and `tech_data/` for research.
- Fire (`fire_data/`), and how many natives come (`wave_data/`).
- What is special about one type, such as the charge of the Knight, in its data file.
- Prices, in the data files too.
