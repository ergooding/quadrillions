# The campaign

- **`Campaign` has the rules, and `SectorScreen` only shows them.** It is plain data that is saved after every change. Anything new that must last goes in `save` and `load_saved`, and an older save must still load.
- **Never replace a saved campaign unasked.** If it `has_progress`, or can't be read, ask before `begin_new`, as `NewCampaignWindow` does.
- **A saved game of an expedition has its campaign in it**, in the form of `to_data`. Loading one brings that back, and asks first if the player loses something by it (`GameRun.lost_campaign`).
- **A run knows nothing of the campaign.** It gets a `RunSetup`, and `GameRun` reports back how it ended.
- **Tests must set `path`** or leave `Campaign.current` empty, or they overwrite the player's campaign.
- **A new doctrine** is a file in `resources/doctrines/`, and a small modifier one in `resources/modifiers/`, both listed in `resources/campaign_data/standard.tres`. Write what it does into `rule`, with the numbers in `amounts`, and make it true with a `TypeChange` (a setting of a part, or a new part, for some types) or the `Creed`. If no setting does it yet, add one to the part and let its system act on it. Never ask for the id of a doctrine. The numbers in `amounts` and in the change must be the same. Try it out with the Doctrines button of debug mode, which lists what `standard.tres` does.
- **It must not break the rest**: no step of the ramp is skipped, the route preview stays true, no unit gets more health than a wall, and a siege with it (`doctrines=1`, see [telemetry](../telemetry/CLAUDE.md)) costs about the same.
- **Show what it comes to** for one building or unit in `DoctrineFacts.now_of`, if that differs from one to the next.
- **Read small modifiers from `held_modifiers` or `assets`.** `modifiers` lists the picks, and one can be in it up to three times.
- **A technology is kept only after everything it requires** (`can_keep`), and only by winning. Nothing else may hand one out.
- **A kind of world** is a file in `resources/world_types/` with a map recipe, weather, waves and missions, and a place in `resources/campaign_data/standard.tres`. Try many seeds of its map, see [the map](../map/CLAUDE.md).
- **A new world is explored, and a held one defended.** Missions of a kind of world must use a mode that `waits_for_contact`, and the `uprisings` of the recipe one that doesn't.
- **Dice have their own seeds.** Don't draw from those of `_make_sector` for something new, or saved sectors change.
- **The tutorial takes the place of one world** after all dice are rolled (`Campaign.lesson`), so the rest of a sector is the same with and without it.
- **Held worlds only trickle**, by Evan's decision: the first harvest is what brings in a lot. Don't raise `yields` to match what missions ship.
- **What a mission ships grows with the ring** (`shipping_by_ring` of the recipe). Its file has the full amounts; show or check them through `ExportGoal.wanted_at`.
- **Orbit**: what was sent up is safe, and what is on its way is not. Whatever makes a pad launch goes through `Orbit.order`, by hand or by its schedule.
- Every world must stay reachable from the outer ring, whatever the seed.
