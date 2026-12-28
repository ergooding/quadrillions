# The campaign

- **`Campaign` has the rules, and `SectorScreen` only shows them.** It is plain data that is saved after every change. Anything new that must last goes in `save` and `load_saved`, and an older save must still load.
- **Never replace a saved campaign unasked.** If it `has_progress`, or can't be read, ask with a `ConfirmWindow` before `begin_new`.
- **A run knows nothing of the campaign.** It gets a `RunSetup`, and `GameRun` reports back how it ended.
- **What lasts should be options and trade-offs**, not plain strength, or later worlds get too easy. A doctrine that only gives is an exception that needs a reason.
- **A kind of world** is a file in `resources/world_types/` with a map recipe, weather, waves and missions, and a place in `resources/campaign_data/standard.tres`. Try many seeds of its map, see [the map](../map/CLAUDE.md).
- **Orbit**: what was sent up is safe, and what is on its way is not.
- Every world must stay reachable from the outer ring, whatever the seed.
