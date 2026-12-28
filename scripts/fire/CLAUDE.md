# Fire

`Fire` keeps what burns, and `FireRecipe` has the numbers. How it plays is under "Fire" in [DESIGN.md](../../DESIGN.md).

- **What burns depends on its material**: `flammability`, `burn_time` and `heat` in `Substance`. Never check for a type of scenery or building.
- **Something starts a fire** through a setting of its [part](../abilities/CLAUDE.md): `ignites` in `AttackAbility` and `BurstAbility`. `burns` in a burst has the ground itself burn for a while (`scorch`), which hurts whoever is on it but never spreads.
- **A firebreak must hold.** Fire never jumps more than one cell.
- **Fires must die out by themselves.** After changing numbers, test several seeds and worlds: how many trees go, and whether it ends.
- Trees only go through `Terrain.clear`, many at once every `clear_interval`, because the ways are worked out again each time.
- Enemies don't avoid fire. The route preview couldn't show it.
