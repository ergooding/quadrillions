# Telemetry

`Telemetry` is an autoload that measures where the time of every frame goes. F4 shows it, and every run writes it down in the folder `telemetry` of the project, which git ignores. The oldest go first above 20 runs or 100 MB. How fights went is in [records](../records/CLAUDE.md).

- **A new system is measured by itself**, as long as `main.gd` gives it a name and adds it before `_watch_performance`. Marks go behind every named child, because nodes take their turns in the order of the scene.
- **To look into a system**, take `Telemetry.now()` and hand it to `Telemetry.lap(&"System/part", at)` after each part. Do that per frame, never per unit: with thousands of them, measuring would be what takes the time.
- **Work in the background or at the start** goes to `Telemetry.note`, which any thread may call.
- **It only watches.** Nothing in the game may depend on what it finds.
- **Before and after a change for speed**, run the [benchmark](benchmark.gd) on the same computer, with nothing else running, and give both numbers. Its first lines say how. For big waves, run the [siege](siege.gd) too, in which 5,000 natives and 50 towers fight all the time.

## Reading the files

One line of JSON per second, after one with the computer and the map. Times are in milliseconds per frame.

- `scripts`, `draw` and `gpu` are the scripts, what the processor does to draw, and the graphics card. Whichever is above 16.7 keeps the game below 60 frames per second. `drawn` includes waiting for the screen, so it is long in a quick game too.
- `ticks` above 1 means that the game falls behind and catches up, which makes slow frames slower.
- `parts` has every system, and "System/part" is contained in "System".
- `worst_parts` is there when a frame took more than 40 ms. If they don't add up to `worst`, the time went into the engine, drawing or a script that isn't a system.
- Lines with a `job` are work in the background, which takes no time from a frame but decides how old the ways of the natives are. The threads do hold up the scripts a little.
- Lines with `leaving` are written when a run is left: `begins`, then every system once its `_exit_tree` is done, the last one first. If the game froze there, the next system in that order is the one to look at (#116).
