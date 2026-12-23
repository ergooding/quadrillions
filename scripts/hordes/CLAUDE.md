# Enemies and waves

## Adding a type of enemy

1. Copy a file in `resources/enemy_data/` with a new `id`, material, parts, stats and loot. It needs a `MoveAbility` and an `AttackAbility`: see [the building blocks](../abilities/CLAUDE.md).
2. Use it in a wave in `resources/wave_data/standard.tres`.

This needs no code as long as it walks to the Town Hall and fights up close. Behavior that differs, such as attacking from afar, must become a part or setting that any type can use, not a class or an id check for one type. The open ideas are in issues #7 and #8: Evan decides on new types and what they drop.

## Rules

- `EnemyData` holds what a type shares besides its parts, `HordeUnit` what one enemy is doing, and `HordeManager` does the rest.
- **Movement is not here.** Enemies move with `FlowField.step`, and `RoutePreview` runs the same code. See [navigation](../navigation/CLAUDE.md).
- **Enemies don't leave their way** to fight the player's units. They fight what comes within `unit_reach` and go on. Otherwise the preview would be wrong.
- Add enemies only with `HordeManager.spawn`, as the waves and debug mode do.
- Hundreds of enemies are updated every frame. Avoid work that compares all of them with each other, and don't make a node per enemy.
- **Loot:** base enemies always give organic material and a little of one other resource. Any resource may drop, and drops grow with the type.
- Waves start from the native settlements. `settlements` in a wave says how many of them, nearest first.
