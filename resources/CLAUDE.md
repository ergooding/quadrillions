# Data files

Types and numbers live here, so that a new building, unit or enemy needs little or no code.

| Folder | One file is | Rules for adding one |
|---|---|---|
| `building_data/` | a building, or one level of it | [buildings](../scripts/buildings/CLAUDE.md) |
| `combat/` | a table with the health, armor, damage and so on of all units, buildings or natives | [its README](combat/README.md) |
| `improvement_data/` | something about a building that is upgraded in steps, such as damage | [buildings](../scripts/buildings/CLAUDE.md) |
| `unit_data/` | a unit the player can train | [units](../scripts/units/CLAUDE.md) |
| `unit_upgrades/` | a step of the upgrade path of a unit | [the player's units](../scripts/units/CLAUDE.md) |
| `parts/` | a part with the same settings for everything that has it, such as digging in | [the building blocks](../scripts/abilities/CLAUDE.md) |
| `travel/` | a way to move, such as on wheels | [the player's units](../scripts/units/CLAUDE.md) |
| `difficulties/` | how many locals a campaign has | [the campaign](../scripts/campaign/CLAUDE.md) |
| `death_looks/` | how a unit or a local dies | [the player's units](../scripts/units/CLAUDE.md), [locals](../scripts/hordes/CLAUDE.md) |
| `sound_data/` | something that is heard, in `sets/` what each kind of unit, building and native sounds like, and in `standard.tres` how all of it is mixed; the sounds themselves are in `sounds/` | [sound](../scripts/sound/CLAUDE.md) |
| `shot_looks/` | what the shots of a weapon look and sound like | [the building blocks](../scripts/abilities/CLAUDE.md) |
| `enemy_data/` | an enemy | [enemies](../scripts/hordes/CLAUDE.md) |
| `civilizations/` | a civilization of natives | [enemies](../scripts/hordes/CLAUDE.md) |
| `native_buildings/`, `native_groups/` | a building of the natives, a group of them that holds a territory | [enemies](../scripts/hordes/CLAUDE.md) |
| `wave_data/` | the rules that the waves of a run are made by | [enemies](../scripts/hordes/CLAUDE.md) |
| `materials/` | a material and everything that follows from it, see `scripts/substance.gd` | below |
| `models/` | a model, written by a script | [art](../art/CLAUDE.md) |
| `scenery/` | a thing scattered over the map; its meshes are in `parts/` | [the map](../scripts/map/CLAUDE.md) |
| `terrain/` | a kind of ground | [the map](../scripts/map/CLAUDE.md) |
| `map_data/` | what a run starts with, and how its map is made | [the map](../scripts/map/CLAUDE.md) |
| `weather_data/` | the weather of a run | [weather](../scripts/weather/CLAUDE.md) |
| `fire_data/` | how fire spreads and what it does | [fire](../scripts/fire/CLAUDE.md) |
| `tech_data/`, `decree_data/` | a technology (and the tree), a decree | [progress](../scripts/progress/CLAUDE.md) |
| `command_data/` | something a building can be told to do | [buildings](../scripts/buildings/CLAUDE.md) |
| `handbook/` | a written article of the in-game handbook | [the handbook](../scripts/help/CLAUDE.md) |
| `mission_data/`, `game_modes/` | a mission and its goals, a mode such as Exploration | [missions](../scripts/missions/CLAUDE.md) |
| `speakers/` | somebody who talks to the player | [comms](../scripts/comms/CLAUDE.md) |
| `tutorial_data/` | what the quartermaster teaches on the first world | [the tutorial](../scripts/tutorial/CLAUDE.md) |
| `world_types/`, `infrastructure/`, `doctrines/`, `modifiers/`, `campaign_data/` | a kind of world, something the faction can have, and the rules of a campaign | [the campaign](../scripts/campaign/CLAUDE.md) |

- **What a building, unit or local is made of follows from its model**, so don't set `material` in its file. Ask `made_of()`. Set it only to overrule the model, and write the reason into `DECISIONS.md`. Scenery and kinds of ground name theirs.
- **Everything that follows from a material goes into its file in `materials/`**, see [the style guide](materials/CLAUDE.md).
- **What a building, unit, enemy or scattered thing can do is its list of `abilities`.** Read [the building blocks](../scripts/abilities/CLAUDE.md) before adding or combining them.
- **Combat numbers are in the tables in [combat](combat/README.md)**, not in the `.tres`: what has a column there is ignored in the data file. A new unit, building or native needs a row. A column is a line in `CombatTables`.
- **Copy an existing file and edit that.** Each part is a `sub_resource` with its own script as an `ext_resource`. The list looks like `abilities = Array[ExtResource("ability")]([SubResource("MoveAbility")])`, where `ability` is `ability.gd`.
- Only write settings that differ from the default in the script. What each means is in the comment above it there.
- `id` is lowercase with underscores, and unique. Only the levels of one building share an id.
- `hotkey` must be free: see the list in [the interface rules](../scripts/ui/CLAUDE.md). It has to differ from the others on the same page.
- **Walls must be stronger than units.** The health of a unit, times all bonuses and upgrades, stays below that of a wall. `UnitData.full_health` stops at 95% of one.
- **Every tower has less health than a wall**, by its role: the closer it has to stand to the enemy, the more. That also holds with every doctrine that gives towers health.
- **Towers are far stronger than units.** Units and natives fight each other for a long time, and only towers stop a large wave. Keep that apart when you change damage or health: more health for natives needs more damage for towers, not for units.
- Costs use the ids in `Economy`, and never supplies or Intelligence. A new tower gets `intelligence = 1`.
- **At least one fighting unit costs no organic material** and needs no research, because a run starts without any.
- **`description` is one line of a few words**, or empty if the numbers say it all, see "Tooltips are facts" in [scripts/ui](../scripts/ui/CLAUDE.md).
- Numbers you picked yourself are **Unconfirmed** in [DECISIONS.md](../DECISIONS.md). Check that `description` still fits after changing them.
