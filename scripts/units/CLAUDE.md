# The player's units

A unit is a data file made of parts. Read [the building blocks](../abilities/CLAUDE.md) first.

## Adding a type of unit

The skill `/add-unit` goes through all of it, from the idea to the push. In short, it needs no code, apart from an icon:

1. Copy a file in `resources/unit_data/` and give it a new `id`, stats and parts, and a row in `resources/combat/units.csv` for its combat numbers. See [the data file rules](../../resources/CLAUDE.md).
2. List it in the `TrainAbility` of the building that trains it: the Barracks up to medium size, the Factory for larger ones. Each new size needs a new step (`needs_tech`, `needs_level` or `needs_building`). A building with more units than fit on its page puts some on one of its `pages`.
3. Give it a `model` and its `stride`: see [art](../../art/CLAUDE.md). Without a model it is a capsule.
4. Draw an icon for its `id` in `IconArt.PICTURES`.
5. Give it an upgrade path: `upgrades` in its file, see below.
6. Name a `SoundSet` as its `sound`: see [sound](../sound/CLAUDE.md). Without one it sounds like any other.

## Upgrades of a type

- One is a file in `resources/unit_upgrades/`: `unit`, `level`, and what it does. `changes` multiply or add to a number of a part it has, `adds` gives it a part, `on_hit` is what its hits do besides damage, `travel` how it gets around, and `health_factor` is for its health. Its `requires` names the step before it, Grafting for step 2 (Ballistics for units that shoot) and Symbiosis for step 3. Step 3 is two files with `level = 3`, of which the player gets one, with the grafts "3a" and "3b".
- List it in `upgrades` of the unit. The building that trains the unit offers it by itself, on the page for it. For one that shoots, set `upgrades_at = "trajectory_chapel"`. The letters on that page must differ.
- Its `graft` names what shows on the model: a `with p.graft("1"):` in the script in `art/`.
- **Never read a number of a unit from its data file directly.** Ask the part (`AttackAbility.of(data)`) and `UnitData.full_health()`, which count upgrades. A `PlayerUnit` that keeps something from a part must take it on in `refresh`.

If a type seems to need code of its own, what it does is probably a part that doesn't exist yet. Don't add a class or an id check for one type.

## Rules

- `UnitData` holds what every unit of a type shares, `PlayerUnit` what one unit is doing. `UnitManager` moves, fights with and draws all of them.
- Every type is drawn by a `PoseModel`, which has one `MultiMesh` per pose. Enemies use the same. `pose_of_attack` times a blow so that it shows when it lands, and `pose_of_idle` is for who has nothing to do. `work_round` in the data file says how long a round of work takes. Whoever puts a unit to work calls `show_work` while it works.
- **Whether a type closes the way follows from its armor**: `CombatTables` gives those with medium or heavy armor a `BlockAbility` if their file has none. Light ones have none and slip past others.
- **Each unit has a spot of its own,** where it stands and beside those who walk the same way (`ROOM_ON_THE_WAY`). `Crowding` lets as many stand together as `shares` in `armor.csv` says, and sends others to `room_at`, or has them wait for an enemy (`waits_for`), or go past one that a larger unit holds (`slips_past`). What counts as larger is `PlayerUnit.is_larger`. They still slip past those who stand or come towards them, and whoever has a task isn't counted.
- **Every unit has a `role`** in `units.csv`, and somebody it beats and somebody it loses to. Towers stay far stronger than all of them, by Evan's decision, so that units can be balanced against each other in small numbers.
- **A unit that is no longer offered** keeps its file with `is_retired`, so that saved games with it load. Take it out of every `TrainAbility`. The set-aside ones that shoot have no `upgrades_at` yet.
- **Large units and squads** have an `UpkeepAbility`. A type with a `BlockAbility` closes cells while it stands and must leave them (`BuildGrid.leave_stand`) as soon as it walks or dies. `holds` says how many natives fight it at a time. Its place comes from `StandPlanner`, and the outline, the route preview and the unit itself must all use the same one.
- **A shield wall** is a `BlockAbility` with `is_on_order`: `PlayerUnit.wall` is that part, and `block` is null until `UnitManager.order_shield_wall` raises the shields (`is_walled`). So ask `block` for whether a unit closes the way now. Someone in a wall holds its place (`order_at_rest`), and `own_speed` is how fast it walks with its shield up. `abreast` makes the line wide before it gets deep.
- **Units wider than a cell are barriers for each other** while one fights, holds or is dug in (`Barriers`). On their way they must get through each other, or a march holds itself up. Find their ways with `UnitManager._path_for`, not with `NavManager.find_path`, or they run into those who stand.
- **Vehicles and giants** have a square `BlockAbility` and a `travel` with a `width` to match. For those, use `PlayerUnit.width()` and `StandPlanner.find_square`.
- **How a unit gets around is its `Travel`** (`resources/travel/`), a setting of `MoveAbility`. Always pass it to `NavManager.find_path`. Units sent together share one that suits them all (`PlayerUnit.together`).
- **A unit on an elevator has a `ride`** and is moved by `Elevators` only. Whatever moves units or gives them something to do must skip it, as it does one with a `flight`.
- **An army that digs in** gets a `DigInPlan` for all of its units at once. Units in one have the same `camp`; call `leave_camp` to take one out. A type that fights or helps those who do has the shared part `resources/parts/dig_in.tres`. Use `PlayerUnit.attack()` for its attack as it is now, because digging in changes it.
- **A type with `members` is a squad.** Use `PlayerUnit.bodies`, `nearest_spot` and `distance_to` instead of its `position` wherever its real extent counts, such as damage, clicks and range. Members hit through their own `Weapon`.
- A unit or member with a `flight` is being thrown and does nothing else until it stands again.
- **Whoever hurts a unit passes a `Blow`** to `UnitManager.damage`, which says how it dies. `Deaths` shows it, for any model. For a type that is to die in its own way, set its `death` to a `DeathLook`.
- A weapon can be missing: `PlayerUnit.weapon` is null for a unit that can't attack. A `Mover` is always there, but `can_move` may be false.
- **A unit that is hurt and fights nobody goes after its attacker** (`PlayerUnit.assailant`), by Evan's decision, whatever its type. `UnitManager.damage` takes that one from `HordeManager.attacker_id`, so set it before anything of the natives hurts a unit.
- **Work goes through tasks.** A system that puts units to work uses `UnitManager.send`, `hold` and `release`, as `Construction`, `Forestry` and `Gathering` do. Give work only to a unit that `takes_work()`, and respect `was_sent`.
- **Orders come from the player** through `UnitOrders`, which calls `order_move`, `order_attack`, `order_stop`, `order_hold` or `order_turn`. Before a group gets orders, call `make_room_for`, so that its units don't plan around the places they are leaving. An order comes before work, so a system that hands out work needs a `dismiss` that `UnitOrders` calls. For a new order, add it to `UnitOrders.Command` and `HUD.UNIT_ORDERS`, and to `PlayerUnit.Order` if units behave differently under it.
- **`UnitOrders` also sends walking buildings** that are selected with units, through `WalkingBuildings.order_all`. A new order must say in `walkers_for` whether they take part.
- **Places come from `Shelter`**, or units end up on the other side of a wall. For a wide unit pass its `travel` to `StandPlanner.find_square`, or it is sent where it can't go. Don't pick a spot near another by distance alone.
- **Moving a flag doesn't move units.** It only says where the next ones go, and for woodcutters which forest they clear.
- **Who stands in front is decided by parts**, in `Formation.row_of`: whether a type closes the way, can form a shield wall, attacks, blasts and shoots. A new type falls into a row by itself. Don't check for its id. The rows also say who passes whom on the way, in `Passing`, and who goes first through a narrow passage, in `Queueing`.
- Whoever keeps a list of units must drop the dead ones, and use `release` on a unit whose work is done.
- Units look around and find paths only in `_think`, every quarter of a second. Don't search for paths every frame.
- Units on foot walk on a navmesh that includes shallow water, and all others on a `WayGrid`; see [navigation](../navigation/CLAUDE.md). Both have the same walls and gaps as the enemies' flow. Find new paths after `NavManager.navmesh_updated`, not after `BuildGrid.buildings_changed`.
- Every unit takes up supplies (`population`). `Training` counts them, including those in a queue.
- **Gatherers go to the deposit nearest to their node first.** Only an order of the player changes that. Forestry comes before gathering, so `Gathering` lets go of a unit that has a job there.
- **Dense forest is only cleared where the player asks for it**, because forests are part of the defenses. Two things open it besides that: gatherers who use up its last timber, and a giant on its way.
- **Repairing is work** for those who build. `Construction` hands it out like a site, and nothing is repaired without somebody beside it.
