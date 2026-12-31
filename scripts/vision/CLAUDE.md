# What the player sees

`Vision` works out which cells are unexplored, explored or in sight, and finds the settlements of the natives. `FogLook` draws it.

- **Only `Vision` decides what shows.** Whatever draws or picks natives asks `HordeUnit.is_seen` or `Vision.sees`, the minimap and clicks included. Something new that shows natives, or where they are or go, must ask too.
- **Nothing may give away a settlement that isn't known** (`Settlement.is_revealed`): not the route preview, a message, the landing survey or a tooltip. Where the preview leaves something out, it says so.
- **Nothing shows of land that was never explored**, neither its shape nor what is there. Explored land out of sight is dimmed but shows its shape. Whatever tells the player about a spot, such as a label drawn over the screen, asks `Vision.has_explored`.
- `FogLook` draws after everything but rain, the marks of orders (`Terrain.marker_material` with `over_fog`) and the clouds. Rain asks for the fog itself, see `Weather.hide_rain`.
- **Beyond the map the mist is only slightly darker than over unexplored land.** Both are `sky_at` in `sky.gdshaderinc`, and `mist_at` darkens what lies beyond `land_size`. Don't give the mist over the map a height or a look of its own, or a seam shows.
- **The mist may veil the outermost cells of explored land, but not units, buildings and enemies there.** `mist.gdshader` tells them from scenery by their `ROUGHNESS`, see `SCENERY` in `cel.gdshaderinc`. The dark and the mist have soft edges, but what counts as explored doesn't change.
- The look of the mist may only depend on where one looks from and to, never on the land in it. The border of the map is the only exception.
- How dark explored land is stands in `Vision.EXPLORED` for the minimap and in `NOT_NOW` in `fog.gdshader` for the map. `OUT_OF_SIGHT` there must match the alpha of `EXPLORED`.
- **Before the landing nothing shows at all**, in every mode. `main.gd` covers the map with a `FogLook` of its own, and `FogLook.change_to` reveals the landing circle.
- **The first contact is the moment any cell of a settlement comes into sight.** `Vision.settlement_found` starts the waves.
- **How far something sees** is its `SightAbility`. Everything the player owns needs one, except walls. It is a plain circle; heights don't matter.
- The simulation never asks `Vision`: natives and towers do the same with and without fog. Fog is a setting of the `GameMode`, and debug mode can turn it on and off.
