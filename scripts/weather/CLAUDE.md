# Weather

`WeatherMaps` works out clouds, rain and wind. `Weather` runs it in the background and hands the result to the shaders.

- **For now weather only changes how things look.** Letting it change the rules of the game is a decision for Evan.
- **Settings go in `WeatherRecipe`.**
- **A shader that reacts to weather** includes `weather.gdshaderinc`, and its material goes through `Weather.follow`. Plants use `Weather.plant_material`.
- **The maps are made in another thread.** Read them only between two steps, as `Weather._finish_step` does.
- The same map and seed give the same weather, and it stands still while the game is paused.
- Terrain effects that are too strong pin clouds to the hills. After changing them, check that clouds still travel with the wind.
