# Interface

The style is that of Warcraft 2 and StarCraft 1, but all art is our own.

- **Everything is drawn in code**, in chunky pixels: frames and the older icons in `UiArt`, icons in `IconArt`, letters in `PixelFont`. Don't add image or font files, and copy nothing from other games. Use the colors in `UiArt`.
- **The HUD only shows and asks.** It sends a signal, and `main.gd` decides what happens.
- **A selected building offers only its own actions**, and the build menu is hidden. Add actions in `BuildingActions.of`, based on the building's [parts](../abilities/CLAUDE.md), not on its id. If there are more than six, group them in an `ActionPage`.
- **Selected units offer their orders**, listed in `HUD.UNIT_ORDERS`, in place of the build menu. Workers have a button to open it.
- **Commands act on everything selected**, not just the first.
- **Everything works while paused**, except leaving time to pass.
- Buttons must not take focus, or Space would press them instead of pausing. `ConsoleButton` sees to that.
- **Tooltips are short.** What needs more words goes in the [handbook](../help/CLAUDE.md), which F1 opens at what the cursor is on. The title of a tooltip must name the thing for that.
- When something isn't possible, say why. Keep the button clickable but `dimmed`.
- **Icons:** add the `id` to `IconArt.PICTURES`, and also to `OUTSIDE` if it should have the dusk background. Without one, a plain colored block is shown.
- **Keys that are taken:** W, A, S, D, Q, E, R, F (camera), N (navmesh), U (upgrade), G (repair), T (target) and X, C, V, B (tower upgrades) while a building is selected, K, M, P, O (orders, while units are selected), Space, Esc, Delete, F1 (handbook), 1 to 6, Ctrl+Z and Ctrl+Y.
- `PixelFont` only has the characters in `GLYPHS`. Check new text for others.
