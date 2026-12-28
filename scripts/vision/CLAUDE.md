# What the player sees

`Vision` works out which cells are unexplored, explored or in sight, and finds the settlements of the natives. `FogLook` draws it.

- **Only `Vision` decides what shows.** Whatever draws or picks natives asks `HordeUnit.is_seen` or `Vision.sees`, the minimap and clicks included. Something new that shows natives, or where they are or go, must ask too.
- **Nothing may give away a settlement that isn't known** (`Settlement.is_revealed`): not the route preview, a message, the landing survey or a tooltip. Where the preview leaves something out, it says so.
- **The shape of the land always shows**, dark where it is unexplored. Only natives are hidden.
- **The first contact is the moment any cell of a settlement comes into sight.** `Vision.settlement_found` starts the waves.
- **How far something sees** is its `SightAbility`. Everything the player owns needs one, except walls. It is a plain circle; heights don't matter.
- The simulation never asks `Vision`: natives and towers do the same with and without fog. Fog is a setting of the `GameMode`, and debug mode can turn it on and off.
