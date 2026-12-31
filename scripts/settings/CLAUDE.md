# Settings and the drone feed

`Settings` is an autoload with what the player has set about the game itself, kept in `user://settings.cfg`. What belongs to a run or a campaign doesn't go here.

- **A new setting** gets a line in `Settings.DEFAULTS` and one in `SettingsWindow.ROWS`, below the name of its page, which makes its switch, slider or list of choices. A page has room for eleven. Read it with `is_on`, `amount` or `choice` when it is needed, or listen to `changed`. The type of its default is the type it must have.
- **Defaults** are for somebody who never opened the settings. The one place for them is `DEFAULTS`. The file only holds what the player changed, so a new default reaches everybody else.
- **The drone feed only changes how things look**, and how the camera wobbles, which stops when the feed is off. The player must still be able to read numbers at the default strength.
- **Clicks must land on what is under the cursor**, though the glass bends the picture near the rim. The formula is in `TubeGlass` and again in the shader, so change both. What goes from the cursor to the world asks `TubeGlass.to_picture` first, and what is drawn over a spot in the world asks `TubeGlass.to_screen`. Don't bend the picture anywhere else, or for longer than a moment. Over the interface it stays straight.
- **At strength 0 the picture is untouched**, so everything in the shader is multiplied by `strength`, or by `present()` for what has a setting of its own and should be there in full at a low strength.
- **No flashing.** Changes of the whole picture are slow and faint. What is fast stays small. Explosions tear and darken the picture for about a second, but never brighten it, and `DroneFeed` gets used to them so that a barrage can still be watched.
