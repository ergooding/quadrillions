# Resources

`Economy` keeps what the player has and pays out what buildings bring in.

- **Amounts are dictionaries** of resource id to amount, such as `{"money": 30}`. Use the constants (`Economy.MONEY`) in scripts, and `Economy.sum`, `multiply`, `missing` and `describe` rather than handling them yourself.
- **Pay with `Economy.try_spend`**, which takes all or nothing, and check what it returns.
- **Supplies are a limit, not a stock.** They never go in a cost and are not spent. `Training` counts the population. What a shortage does is in `MapRecipe.shortage`, and must never kill anybody.
- **Intelligence is one too**, for towers: `IntelligenceAbility` gives it, and `BuildingData.intelligence` takes it up. `BuildingPlacer.count_intelligence` counts. Whatever adds a tower asks `Economy.can_think_for` first. `Economy.wits` is the share of their damage that towers do when it falls short. Keep that in proportion, or demolishing Habitats, which gives back all they cost, gets the player free towers.
- **Only buildings give supplies and Intelligence** (`Economy.LIMITS`), by Evan's decision. Never loot or finds.
- **Upkeep never kills and never stays owed.** `Economy` takes what there is, and `Weapon` weakens those with an `UpkeepAbility` while `is_unpaid`.
- **The player must not run dry.** Deposits run out, but a map must hold far more than one base gathers in a run. Extraction buildings, their gathering levels and their gatherers cost only money, and enemies can drop every resource that is spent. Keep that true when you change costs.
- **Income must not snowball.** A building that can be repeated and brings in money needs a `falloff`. Its upgrades (`income_factor` of an `ImprovementStep`) wait for levels of the Town Hall.
- **`Economy.changed` comes with every kill.** Whoever listens only notes that something changed, and looks at it later, as `HUD` does.
- Bonuses apply to amounts in fractions; what is left over is carried to the next time. Ask `Economy.income_of` for what a building really brings in, and `income_per_minute` for what to show the player, also for one that isn't built yet.
- **Stone and timber only come in with a unit** that carries them to a node, through `Economy.deliver`. `Gathering` does the rest. How long a batch takes depends on the level of the node: ask `Gathering.work_time_of`, not the `GatherAbility`.
- **Every gain shows over its source.** Use `Economy.gain_from(building, amounts)` or `gain_at(spot, amounts)`, and `LootPopups` floats it up there. `Economy.add` shows nothing: it is for what a run starts with.
- **Loot of kills** goes through `LootPopups.show_loot` instead, which adds it up. Don't show anything per kill.
- **Finds pay out once**, through `Finds`. What is worth much lies where natives guard it.
- What a building brings in is one of its [parts](../abilities/CLAUDE.md), not a special case here.
- A new resource is Evan's decision. It needs an entry in `NAMES`, help in `HUD.RESOURCE_HELP`, an icon and room in the top bar.
