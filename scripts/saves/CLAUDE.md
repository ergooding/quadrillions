# Saved games

A saved game is one dictionary that `main.gd` puts together in `_describe_run` and spreads out again in `_restore_run`. Every system describes itself. How it plays is under "Saved games" in [DESIGN.md](../../DESIGN.md).

- **Whatever a system keeps about a run must be saved**, or a loaded run goes on differently without anybody noticing. Something new in an object that is described by a list called `SAVED` gets its name in that list. A new system gets `save` and `restore`, and a line in both functions of `main.gd`.
- **Leave out what follows from the rest**: paths, flow fields, the navmesh, what is in sight, who is close to whom, meshes. They are worked out again after loading. So a saved game says nothing about how route finding and the movement of natives are built, and they can be replaced without breaking it.
- **Only plain values.** `var_to_bytes` runs without objects, so an object would silently come back as something else. Name things on the map with `SaveLinks.number_of`, and data files with `SaveLinks.path_of`.
- **Everybody has to be there before anybody is told about others.** `placer.restore`, `UnitManager.bring_back` and `HordeManager.bring_back` make them, and the `restore` functions come after that. The health of buildings comes last, because what makes them stronger has to be known first.
- **Nothing may be announced while loading**: `_wire_signals` comes after it. Don't pay, count or give anything a second time either.
- **A loaded game stands still**, so what is drawn in a step of the simulation has to be drawn once by hand, as `show_all` does.
- **An older saved game should still load.** Give what it may lack a default, with `saved.get(name, default)`. `SaveLinks.put` keeps what is there. Moving or renaming a data file breaks saved games that name it. Only raise `SavedGames.VERSION` if there is no other way, because then the older ones can't be played any more.
- **Test it by saving, loading and saving again**: both dictionaries must be the same. Then let the loaded run go on for a while. Use another `SavedGames.folder`, or you delete the player's games.

Not saved, on purpose: shots in the air, bodies and stains, what can be undone, what is selected, and who waits for an elevator, who walks up to it again.
