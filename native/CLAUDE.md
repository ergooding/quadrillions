# Native code (C++)

Work that has to be done for thousands of natives or for every cell of the map, as a GDExtension. GDScript decides, and this does the sums.

| Class | Does | Used by |
|---|---|---|
| `FlowCore` | the heights of a flow field, and every step of a native | `FlowField`, `FlowGround` |
| `Swarm` | all natives at once: moving, being slowed, stunned and poisoned, targets, buckets, the thrown and the dead, their pictures | `HordeManager`, `TowerSystem`, `EnemyIndex` |
| `SwarmBody`, `WeaponCore`, `FlightCore` | the numbers of one native, one weapon and one flight, which scripts extend | `FlowBody`, `Weapon`, `Flight` |
| `GroundMesher` | the triangles of the ground | `GroundField` |
| `FluidCore` | drops that fly, and the layer of fluid on the ground and walls | `Fluids` |
| `Flood` | the nearest deposit on foot | `Gathering` |

## Rules

- **Build after every change** with `bash native/build.sh`, and commit both files in `bin/` with the source. Nobody who plays has a compiler, Evan's PC included, and there is no version in GDScript to fall back on. The script says what it needs. It runs on Linux, such as in the cloud.
- **Everything changes at once.** A library that lacks a method its script calls stops the game from loading.
- **No numbers of the game here.** They are in the scripts, such as `NUMBERS` in `flow_field.gd`, and are handed over.
- **One call for many.** Hand over packed arrays. A call per native costs more than it saves.
- **Some rules are here and in a script:** which pose a native shows (`PoseModel`) and what a weapon reaches (`AttackAbility`). Change both together.
- **One thread at a time for each `FlowCore`.** Even following it may still make the ways through buildings, which are left until somebody needs them. Several of them on several threads are fine. What else must hold for movement is in [navigation](../scripts/navigation/CLAUDE.md).
- **The same on Windows and Linux.** Seeds must give the same ways everywhere, so leave `-ffp-contract=off` in, and don't use `-ffast-math`.
- `src/` has a `.gdignore`, so Godot doesn't look into it.
- **`.godot/extension_list.cfg` is in the repository**, although Godot makes the rest of that folder. Without it, the first import of a fresh checkout doesn't know the classes from here: it prints a script error for everything that uses them, and it crashed when tried with Godot for Windows under Wine.
- On Windows, a running game keeps the library open, so it can't be replaced before the game is closed.
- **Test a change to the movement against the old library:** the same seeds, types and walls must give the same ways, unless the change is meant to alter them.
