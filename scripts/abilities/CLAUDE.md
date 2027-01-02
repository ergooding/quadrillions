# Building blocks

A building, unit, enemy or scattered thing (rocks, trees) is what its parts make it. A type lists its parts under `abilities` in its data file, at most one of each kind, and any mix must work. Why: "Buildings and units are made of shared parts" in [DECISIONS.md](../../DECISIONS.md), later extended to everything.

## Rules

- **Look for an existing part first.** If one nearly fits, give it a setting rather than making a second one.
- **A part only holds settings.** The work is done by a system, for everything that has the part.
- **Ask for the part, not the type:** `AttackAbility.of(data)` gives null if there is none. Never check an id to find out what something can do.
- **Share code.** Buildings, units and enemies attack with `Weapon`, and buildings and units walk with `Mover`. A rule both need goes in the part itself, like `AttackAbility.can_reach`.
- **Every attack from afar has a `look`**, a `ShotLook` from `resources/shot_looks/`. Reuse one or add a file; don't draw shots anywhere but in `Shots`.
- **What fires in bursts** has `rounds` and `reload`, and with a `salvo` a `cone` if it shouldn't spray all around. Show and compare it by `mean_interval()`, not `interval`. If it is fast, also set `imbued_every`, so that its elements don't work ten times a second, and in its look `heard_every`, with a sound of as many shots.
- **Every blow by hand shows where it lands**, by itself: `slash.tres`, `pierce.tres` or `crush.tres` in `resources/impact_looks/`, by its type of damage. An attack with a `look` shows that instead.
- **A heavy blow by hand, or a large shell, has an `impact`**, an `ImpactLook` from `resources/impact_looks/`. What flies off comes from the material that was hit, not from the look. Only giants have one that `is_like_blast`, which the camera and its reception feel as an explosion of the size in `shake`.
- **A tower's shot that goes on** through those behind its target has `goes_through`. A unit's `line` hits everybody on the way with all of its damage instead.
- **Only towers miss**, by `accuracy`, `far_accuracy` and `strays` in the table. Ask `Weapon.whom_it_hits` before a shot at one target does anything.
- **To throw things**, give an attack or a burst a `Push`. Never move anybody yourself: `HordeManager.push` and `UnitManager.push` do it with a `Flight`, which keeps them out of walls. How heavy a type is belongs in its `MoveAbility`.
- **A sweep** is an attack with an `arc`, which hits everybody in it when it lands, after its `wind_up`. With a `look` it is a blast, which `Shots.fan` draws and which sounds like a gun. The `build_up` of its look is heard during the `wind_up`, and `follows_target` turns it with its target until it lands. `full_range` and `far_share` make it weaker further away. `at_close` gives a unit that shoots a second attack for those next to it. Only units have either so far.
- **Pass on the `KillCount`** of whoever attacks when something new hurts natives, or its kills are nobody's.
- **What a hit does besides damage**, such as slowing, is a `HitEffect` in the `on_hit` of the attack. Only natives feel it so far.
- **Fire, cold, lightning and poison are `Element`s**, files in `resources/elements/`. Name one in the `elements` of an attack or of thorns. A new one is a new file, plus an improvement and a technology if towers get it. If an effect is missing, add it to `HitEffect`. Never ask which element something has.
- **What two elements do together is a `Reaction`**, in the `Creed` of a doctrine. A new pair is a new doctrine file with one. If a state or trigger is missing, add it to `Reaction` and tell `HordeManager.react` of it. One must not be able to set itself off again: have it use up its state, or do something that isn't its own trigger.
- **What only one kind of thing has** goes in its own data class, such as `footprint` in `BuildingData`. What a thing can *do* is a part.

## Adding a part

1. Add `<name>_ability.gd` here: `class_name <Name>Ability`, `extends Ability`, exported settings with a comment and unit each, and a static `of` like the others have.
2. Let a system act on it, a new one if none fits. For buildings, also follow [the building signals](../buildings/CLAUDE.md).
3. Say in the comment on top which system does the work, and for what: buildings, units, enemies or scenery.
4. Show it to the player: `HUD` prints the stats, and `BuildingActions.of` lists the actions of a building.
5. Add it to a data file, and to "Abilities" in [TECH.md](../../TECH.md) and [DESIGN.md](../../DESIGN.md).

## Which system does what

| Part | For buildings | For units | For enemies | For scenery |
|---|---|---|---|---|
| `AttackAbility` | `TowerSystem` | `UnitManager` | `HordeManager` | – |
| `ArmorAbility` | `HordeManager` | `UnitManager` | `HordeManager` | – |
| `MendAbility` | `BuildingPowers` | `UnitManager` | `HordeManager` | – |
| `StompAbility` | `BuildingPowers` | – | – | – |
| `ThornsAbility` | `HordeManager`, and `HardGround` for who walks beside it | `HordeManager` | – | – |
| `AltarAbility` | `TowerSystem`, while it stands still | – | – | – |
| `JoinAbility` | `Masonry`, `FlowLayout` | – | – | – |
| `StallAbility` | `HardGround` | – | – | – |
| `TrophyAbility` | – | `PlayerUnit` | – | – |
| `AuraAbility`, `LeechAbility`, `PackAbility`, `FrenzyAbility`, `DecoyAbility`, `RiseAbility`, `LandingAbility` | – | `UnitTraits` | – | – |
| `NoticeAbility` | – | `Territories`, `Holding` | – | – |
| `BurstAbility` | – | `UnitManager` | `HordeManager` | – |
| `ShieldAbility` | – | – | `HordeManager` | – |
| `ChargeAbility` | – | – | `FlowCore::step` runs, `HordeManager` strikes; waves only | – |
| `CrewAbility` | – | – | `HordeManager` | – |
| `MoveAbility` | `WalkingBuildings` | `UnitManager` | `HordeManager` | – |
| `IncomeAbility`, `SuppliesAbility`, `IntelligenceAbility` | `Economy` | – | – | – |
| `ExtractAbility` | `Gathering` | – | – | – |
| `GatherAbility` | – | `Gathering` | – | – |
| `UpkeepAbility` | `Economy` | `Economy`, added up by `Training` | – | – |
| `TrainAbility` | `Training` | – | – | – |
| `ResearchAbility` | `Research` | – | – | – |
| `GovernAbility` | `Government` | – | – | – |
| `OrbitAbility` | `Orbit` | – | – | – |
| `TerritoryAbility` | `BuildArea` | – | – | – |
| `BuildAbility` | – | `Construction` | – | – |
| `FellAbility` | – | `Forestry` | – | – |
| `BlockAbility` | always block | `UnitManager`, while they stand | – | `Terrain` |
| `DigInAbility` | – | `UnitManager`, for a whole army | – | – |
| `ElevatorAbility` | `Elevators` | – | – | – |
| `LowerAbility` | `Lowering` | – | – | – |
| `SightAbility` | `Vision` | `Vision` | – | – |
| `DepositAbility` | – | – | – | `Gathering` |
| `FellableAbility` | – | – | – | `Forestry` |
| `FindAbility` | – | – | – | `Finds` |

**Native buildings** have a data class of their own, `NativeBuildingData`, and `NativeBuildings` does the work for their `SendAbility`, `GuardAbility`, `AttackAbility` and `MendAbility`.

A part does nothing where the table has a dash. To use it there, extend a system first.
