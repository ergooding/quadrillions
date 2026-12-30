# Interface

The style is that of Warcraft 2 and StarCraft 1, a little finer, towards Diablo 2, but all art is our own.

- **Everything is drawn in code**, in hard pixels: frames and the older icons in `UiArt`, icons in `IconArt`, letters in `PixelFont`. Things with a model get a picture of it as their icon, from `IconStudio`. Don't add image or font files, and copy nothing from other games. Use the colors in `UiArt`.
- **Never smooth anything:** no linear filter, antialiasing or soft scaling. Use `UiArt.FILTER`. Only the [drone feed](../settings/CLAUDE.md), which the player can turn off, goes over it.
- **The map comes first.** Nothing stays on the screen that isn't needed all the time. A number that always counts goes in the top bar, and what belongs to a selection in the panel that only shows then. Anything else goes in `GameMenu` or a window of its own, not in a button or panel over the map.
- **There are three kinds of surfaces.** A plate (`FramedPanel`) for what stands at the edge of the window, with the outer side of its frame beyond that edge, and for windows. A slip (`is_slip`) for what lies on the map or comes and goes, such as tooltips and the mission. A screen in a plate for what is read. Don't draw another.
- **The narrowest window is 1280 units wide**, and the panels at the bottom fill exactly that. Wider ones, or a smaller interface size in the settings, show more of the map. Ultrawide ones (`HUD.is_wide`) have a layout of their own, so check both. Where the panels at the bottom are comes only from `_minimap_area`, `_info_area` and `_commands_area`. Sizes are constants in `HUD`; `covered_top`, `covered_bottom` and `shows_map_in` tell others what is open.
- **What costs something shows a `Price`**, on its button and in its tooltip. Don't write costs in the text.
- **What gets compared is a labelled fact, not a sentence**: an icon with a number (`AmountRow`) or a bar, always in the same place. Long text comes last and dimmed. What a unit or tower can do is a tile in `StatTiles`, with the number as it is now, bonuses and shortages included.
- **The HUD only shows and asks.** It sends a signal, and `main.gd` decides what happens.
- **A selected building offers only its own actions**, and the build menu is hidden. Add actions in `BuildingActions.of`, based on the building's [parts](../abilities/CLAUDE.md), not on its id. If there are more than eight, group them in an `ActionPage`.
- **Cancel and Back are never the same button.** `cancel_requested` calls off an action and `back_requested` leaves a menu, and neither ever does the other's job. Each has a fixed place (`CANCEL_SLOT`, `BACK_SIZE`) that stays empty while it isn't needed. Don't put anything else there, in windows and on other screens either. Esc drops what is in hand and goes back, but never calls off what was paid for.
- **Selected units offer their orders**, listed in `HUD.UNIT_ORDERS`, in place of the build menu. Workers have a button to open it.
- **Commands act on everything selected**, not just the first. What only fits one type, such as an upgrade, is for the type that leads, which `SelectionIcons` frames in gold.
- **Everything works while paused**, except leaving time to pass.
- Buttons must not take focus, or Space would press them instead of pausing. `ConsoleButton` sees to that.
- **A window over the game** is a `ModalWindow`. Use one for what has to be compared side by side, such as policies, and buttons for the rest. What something gives is `UiArt.GREEN` and what it takes `UiArt.RED`, always with a plus or minus too.
- **What the player is asked to do** is a `PlayerTask` in `HUD.task`. The HUD shows it over the map and in the box of the mission, and works out itself which button the arrow points at.
- **Something to tick** is a `ConsoleCheck`. Settings that are on or off have a button instead.
- **Before something that can't be taken back**, ask with `ConfirmWindow.ask`. Name what is lost, and label the buttons with what they do.
- **Tooltips are short.** What needs more words goes in the [handbook](../help/CLAUDE.md), which F1 opens at what the cursor is on. The title of a tooltip must name the thing for that.
- **What is left in deposits** is drawn by `DepositLabels`, at the cursor, while Alt is held, and for what is being placed or selected.
- When something isn't possible, say why. Keep the button clickable but `dimmed`.
- **Icons:** add the `id` to `IconArt.PICTURES`, and also to `OUTSIDE` if it should have the dusk background. Without one, a plain colored block is shown.
- **Keys follow Warcraft 3.** "Controls" in [DESIGN.md](../../DESIGN.md) lists them. Before picking one, look up what the counterpart in Warcraft 3 uses, and otherwise take a letter of the name. Update that list and `resources/handbook/controls.tres` in the same push.
- **Every button has a letter, and it only works while the button shows.** So it must differ from the others on its page, and from X (demolish) for buildings. The letters of all buildings in the build menu must differ from each other, from I, M and D (its pages), and from N, E, P and Q (the shapes for drawing walls).
- **Letters are only for buttons**, except Q and E, which turn the building that is being placed. What works at any time gets another key. Taken: numbers (groups), arrow keys, Insert, Delete, Home, End, Page Up and Page Down (camera), Space, Pause, F10 (settings), Esc, Enter, Tab, Backspace, Alt, F1, F2 (policies), F3 (drone feed), F4 (performance), F5, F6 and F7 (saved games), F8, the key left of 1, F9, F11 (next wave), F12 (navmesh), Ctrl+Z and Ctrl+Y.
- `PixelFont` only has the characters in `GLYPHS`. Check new text for others.
- **The interface looks at the game ten times a second** (`HUD.REFRESH_INTERVAL`), and at once after a key or click. Don't add work for every frame; only what follows the cursor needs it.
