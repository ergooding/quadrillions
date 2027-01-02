# Enemies, waves and native buildings

## Adding a type of enemy

1. Copy a file in `resources/enemy_data/` with a new `id`, parts, stats and loot, and add a row to `resources/combat/natives.csv` for its combat numbers (`native_buildings.csv` for a building). It needs a `MoveAbility` and an `AttackAbility`: see [the building blocks](../abilities/CLAUDE.md).
2. Give it a `model` and its `stride`: see [art](../../art/CLAUDE.md). Without a model it is a capsule in its `color`.
3. Put it in the place of its role in a file in `resources/civilizations/`. A new role goes into `Civilization.Role` and needs somebody in every civilization, and a `WaveOption` in the files in `resources/wave_data/`: from which wave on it comes, and how often. How much of a wave one takes up follows from its size in `resources/combat/`, times `counts_as`.

**A new civilization** is a file in `resources/civilizations/`, listed in `Civilization.ALL` and in `resources/campaign_data/`. It needs somebody for each role, its buildings, a `march` and sound sets ([sound](../sound/CLAUDE.md)) and a model for its square.

This needs no code if the parts exist: armor, shields, charges, shooting, mending, bursting and crews do. Other behavior must become a part or setting that any type can use, not a class or an id check for one type.

## Rules

- **Natives are civilizations**, never "savages": not tribal, animal or lesser in looks, names or text, at any level of technology. The player is the monster. Why: "The natives are civilizations, and the player is the monster" in [DECISIONS.md](../../DECISIONS.md).
- **Each civilization fights its own way**, and a change to one must keep all three about equally strong: compare them against the same defenses. When you change how one fights, change its `tactics` and `answer`.
- **Waves and groups name roles**, not types, so that they work for every civilization. Texts that are about all natives do so too: "heavy troops", "main hall".
- `EnemyData` holds what a type shares besides its parts, `HordeUnit` what one enemy is doing, and `HordeManager` does the rest.
- **Movement is not here.** Enemies move with `FlowField.move`, and `RoutePreview` goes the same steps with `follow`. See [navigation](../navigation/CLAUDE.md).
- **Pass the way of a hit** to `damage_unit`, because the dead fall that way, and the kinds of damage, because they say how it dies. Set `splats` in the data of a type that is too small to fall over. How wet it is comes from its size (`fluids` in [sizes.csv](../../resources/combat/sizes.csv)). For one that is to die in its own way, set its `death` to a `DeathLook`.
- **Something large shows its health by what it has lost.** Give a new giant parts that come loose (`breaks`, see [art](../../art/CLAUDE.md)) and a `DeathLook` of its own.
- **Something large shows where its blows land.** Give a new giant `front`, `arm_length` and `arm_height`, measured from its model in the pose of the blow and times its `size`, and an `impact` if it strikes by hand. For one that shoots, they say where its shots leave it. Check it against a wall, a tower and a unit, from the side.
- An enemy with a `flight` is being thrown and does nothing else. Whatever gives enemies something to do must skip it.
- **What enemies go for** is decided by the flow alone: the Town Hall, and other buildings by their `target_distance`. Don't pick targets per enemy, or the preview would be wrong.
- **Enemies of a wave don't leave their way** to fight the player's units. They fight what comes within `unit_reach` and go on. Otherwise the preview would be wrong. The one exception is `Holding`: a unit near the way draws a few of them, as many as it `holds` if it closes the way, or else as it `draws`. Start a fight only through `engage`, which keeps to that number.
- **What the ground does to natives** besides slowing them, such as the spikes of a wall or a Market where they stop, is in `HardGround`, by cell and not by comparing them with every building.
- **Only `HitEffect.frightens` and a doctrine (`Creed.dread_seconds`) make natives of a wave run off their way** besides that. Keep it short and for small ones.
- **Every native must be able to attack every unit and building**, and to look for another target when it can't get to one. Test a new type of native, unit or building for it, wide and climbing ones too.
- **The arrows of the route preview are moved by their shader** (`route_arrows.gdshader`). There are thousands, and planning mustn't cost more than a wave. Do nothing per arrow and frame in a script.
- Add enemies only with `HordeManager.spawn`, as the waves and debug mode do.
- `PoseModel` draws them, with one `MultiMesh` per type and pose. Keep a pose near 1,000 triangles, because 5,000 enemies can be on screen.
- `CrowdShade` darkens the ground and the bodies in a crowd. A new material that should show it includes `crowd_shade.gdshaderinc` and is passed to `CrowdShade.follow`.
- `HordeUnit.size` and `radius` are only looks. Where an enemy goes and what it reaches must not depend on them.
- **Waves come from rules**, not from lists. `WavePlan` must give the same waves for the same seed and danger. It must not use the global `randf()`.
- Thousands of enemies are updated every frame. Avoid work that compares all of them with each other, and don't make a node per enemy. Work for each of them that grows with the swarm belongs in one call to [native](../../native/CLAUDE.md) code.
- **Loot:** base enemies, light troops included, always give organic material and a little of one other resource. Any resource that is spent may drop, and drops grow with the type. `HordeManager.loot_share` makes those of a large wave give less, so an amount in a data file is what one outside of a wave gives.
- **Waves are hordes**, dense, long and mostly weak natives, so that towers get to churn through them. In Exploration the first is small if the player finds the locals early. In a mode with `more_light_troops` it is a horde too, by Evan's decision, but the four towers that a run can start with must hold it. When you change `WaveSchedule`, check the number of natives, the seconds they set out over and how many come per settlement and second.
- **A light local survives a couple of shots** of any tower that shoots fast, before upgrades, so that a swarm can build up in front of a few towers. About 500 should be a little tricky without a maze. Both are Evan's. Whoever changes health, armor or tower damage checks this, and that foot soldiers stay tougher.
- **What tears down walls must not come as a surprise**, by Evan's decision: every step in size between light troops and war machines is seen in small numbers before the next. Throwers and heavy troops have an `always_share` in every `wave_data` file, and war machines start with one. Check it for a run with a head start too (`WavePlan.set_wait`), which skips the early waves.
- **Sizes should differ to the eye**, between types (`size`) and within one (`variety`). `height` and `stride` grow with `size`.
- **Light troops are the swarm.** They are the `plain` role in every `wave_data` file. No other type may outnumber them.
- Waves start from the native buildings with a `SendAbility`, from more settlements as the run goes on, the first one contacted first and then the nearest. The strength of a wave shrinks with the share of senders that still stand.
- **Natives come out on the cleared ground of their settlement** (`NativeBuilding.way_out`). It ends at cliffs, water and trees, and whoever starts in a closed cell stands there forever.
- **Only settlements that know about the player send waves**: those that were met, until `do_all_know`. Beating them never keeps the others away, by Evan's decision. Ask `WaveSpawner.senders_of`, not the map.
- **Without contact there are no waves** in a mode that `waits_for_contact`.
- **Who lives in a territory has a `territory`** and is no raider: don't count it for waves, wins or crowds (`HordeManager.raider_count`).
- **A native building** is a `NativeBuilding`, a `HordeUnit` that stands still, so everything can hit it. Targets are picked among natives first and buildings last. A new type is a file in `resources/native_buildings/` with a model and a place in a `Civilization`.
- **Strong ones hit rarely and hard.** Heavy troops, war machines and giants have a long `interval`, a `Push` that throws whoever stands in front, and an `impact` that shakes the ground. Evan wants to see how strong somebody is before the fight.
- **Whom one goes for out in the world** can be set with `hunts`: others seem further away to it. A wave never leaves its way for that.
- **Who beats whom** is checked against `matches.csv`, see [the combat tables](../../resources/combat/README.md#who-beats-whom). A new native or unit needs a role there and its fights measured.
- **Groups that hold a post** are files in `resources/native_groups/`. One with heavy troops or a war machine needs a `home_distance`, so that it isn't near the start.
- **Natives of a territory chase** the player beyond it (`pursuit_range` and `pursuit_time` in `EnemyData`), so that they can be pulled towards defenses. Don't hold them back at its edge.
- Look up enemies near a spot with `HordeManager`'s buckets.
- **What every native does in every tick is in `Swarm`** ([native](../../native/CLAUDE.md)): moving, the clock of its weapon, being thrown, the grid of buckets and the pictures. `HordeUnit` keeps its numbers there, in `SwarmBody`. GDScript only gets those that something happens to. It has the same natives in the same order as `units`: whoever adds one there calls `swarm.add` too, and the dead leave both in `_compact_dead_units`.
- **What happens per hit or per kill must be quick**, because a volley into a crowd kills a hundred in one tick. Write it down, and work it out once per picture.
- **Locals need room where they stand, never where they walk.** `Swarm.settle` says who fights and who waits (`has_no_room`), by `shares` in the combat tables. Whatever lets a native strike must skip those who wait or are on their way to their place (`is_moving_up`). At a building they press on instead (`_press_on`), or closed walls would hold forever.
