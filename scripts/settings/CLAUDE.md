# Settings and the drone feed

`Settings` is an autoload with what the player has set about the game itself, kept in `user://settings.cfg`. What belongs to a run or a campaign doesn't go here.

- **A new setting** gets a line in `Settings.DEFAULTS` and one in `SettingsWindow.ROWS`, below the name of its page, which makes its switch or slider. A page has room for ten. Read it with `is_on` or `amount` when it is needed, or listen to `changed`. The type of its default is the type it must have.
- **Defaults** are for somebody who never opened the settings. The one place for them is `DEFAULTS`. The file only holds what the player changed, so a new default reaches everybody else.
- **The drone feed only changes how things look**, and how the camera wobbles, which stops when the feed is off. Don't bend or move the picture for long: clicks must land on what is under the cursor, and the player must still be able to read numbers at the default strength.
- **At strength 0 the picture is untouched**, so everything in the shader is multiplied by `strength`, or by `present()` for what has a setting of its own and should be there in full at a low strength.
- **No flashing.** Changes of the whole picture are slow and faint. What is fast stays small.
