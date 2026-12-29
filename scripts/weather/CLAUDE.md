# Weather

`WeatherMaps` works out clouds, rain and wind. `Weather` runs it in the background and hands the result to the shaders.

- **Weather changes the rules only through [fire](../fire/CLAUDE.md)**, which wind drives and rain puts out. More of that is a decision for Evan.
- A system that goes along with the weather listens to `Weather.stepped`, when the maps can be read safely.
- **Settings go in `WeatherRecipe`.**
- **A shader that reacts to weather** includes `weather.gdshaderinc`, and its material goes through `Weather.follow`. Plants use `Weather.plant_material`.
- **The maps are made in another thread.** Read them only between two steps, as `Weather._finish_step` does.
- The same map and seed give the same weather, and it stands still while the game is paused.
- **Clouds, shade and rain must match.** What shapes a cloud goes in `smooth_cloud_shade`, which the shade, the clouds and the sky use.
- **Clouds must not hide the battle.** They only show from above `Weather.CLOUDS_FROM`, which is higher than the camera used to go.
- Terrain effects that are too strong pin clouds to the hills. After changing them, check that clouds still travel with the wind.
