# Sound

`BattleSound` is what the player hears. How it should sound is under "Sound" in [DESIGN.md](../../DESIGN.md), and all numbers are in `resources/sound_data/standard.tres` (`SoundRecipe`).

| Part | Does |
|---|---|
| `SoundVoices` | what is heard once: shots, blows, deaths, explosions |
| `CrowdSounds` | the natives, as a few crowds and never one by one |
| `SoundAlerts` | what the player must never miss |
| `BattleMusic` | the music, whose layers come and go with the mood of the fight |
| `MusicTurns`, `PiecePlayer` | which piece of several is on, in a run and in the menu, and how one takes over from another |
| `SoundEar` | where the player listens from: how loud something is, on which side, and whether the direct feed has it |
| `SoundMixer` | the buses, and what the drone's microphone does |
| `CommsVoice` in [comms](../comms/CLAUDE.md) | the chatter of whoever talks to the player, on every screen |
| `Crackle` | the snaps of its antenna |

- **It only listens.** Nothing in the game may depend on it. It is null where nobody made one, so ask before you call it.
- **Thousands fight at once, so nobody has a sound of their own.** Report that something happened with `hear`, which only writes it down. What happens at the same moment in the same place becomes one sound, `many` of its `SoundKind`. Never make a player per unit.
- **The drone is tinny and the direct feed is not**, and Evan wants that difference to be large. A new gun or explosion needs a `close` version in its `SoundKind`, with a crack and a deep boom.
- **Model what happens, not one source.** Evan finds sounds better that are stacked from the several things that happen in them, each at its own time: a gun is a mechanism, a crack, a blast, a barrel, a casing and an echo, and a march is many people with their own pace and gear. `art/stacker/` does that: `stack.js` has the parts, `units.json` says how much of each a gun or a march has, and `game_sounds.json` which files come out of it and how loud. `art/sounds.py` runs it.
- **What a unit does sounds like what it is made of.** Its step, blow and death are stacked from its materials and moving parts: follow [Sounds from materials](../../resources/materials/CLAUDE.md#sounds-from-materials).
- **A new sound that is heard once** is a `SoundKind` file in `resources/sound_data/`. A weapon names it in its `ShotLook`, who strikes by hand or dies in their `SoundSet`, and anything else gets a line in `SoundRecipe`.
- **A new unit, building or native names a `SoundSet`** from `resources/sound_data/sets/` under `sound`: its blow, its step and its death. Share one with whatever is alike, because everybody who uses the same `SoundKind` in a place is heard as one, and a voice is scarce. What a set leaves out comes from the recipe. Never ask for an id in code.
- **A noise needs a reason the player can see.** Evan found a loop that played while a unit was selected confusing, so nobody who can move has one. Steps come from the ground that is covered: each selected unit, and each member of a squad, plays the `step` of its `SoundSet` as it walks. Giants and walking buildings are `is_always_heard`, and have a `step_in_group` without the motor for when several walk. Evan found a high motor squeaky, and obnoxious in numbers: keep what repeats low and soft. A loop (`own`) is for a building that stands still, and has no beat.
- **What one walks through is heard of everybody**, by `slosh` and `goo` of `SoundRecipe`, at each step (`_hear_wet`). `Fluids` says where it is wet, and `PlayerUnit.depth` how deep the water is. Keep both soft and low, because an army that wades repeats them all the time.
- **Several pieces take turns**, and never in the middle of a battle. A new one for runs goes in the `music` of `standard.tres`, and one for the menu in `PIECES` of `MenuMusic`. `MusicTurns` picks at random, but never the one that was heard last. Evan wants variation, so give it a key, a pace and a lead of its own, and make each mood as loud as in the others.
- **Music** is a `MusicPiece` in `resources/sound_data/music/`. Its layers are exactly as long as each other, close without a gap, and say in which mood they are heard. The `art/music*.py` scripts make them, one per piece. Original music only. `stir` counts blows and deaths, and that decides the mood.
- **Outside of a run**, `MenuMusic` plays. A new screen there calls `MenuMusic.begin`, which changes nothing if it is already on. The `art/menu_music*.py` scripts make the pieces.
- **Blows clank and crush, and never drum.** Evan wants metal that gives way, not a steady drumbeat. In `art/sounds.py`, build a blow from `plate`, `crumple` and `weight`, without a low `tone` that falls, and give it no clear note, which rings like a bell. Keep a footstep under about 1,000 Hz.
- **Whoever is selected is up front.** Evan wants a unit's own blows to be very prominent in its direct feed. Pass who strikes to `struck`, and set `is_blow` in the `SoundKind` of a new blow. `own_blows_louder` and `other_blows_less` in `SoundRecipe` say by how much. Its `close` version, made with `deepened`, adds the bass, and only the selected play it. The bass doesn't slide down, because that is what drummed.
- **The direct feed is louder than the drone.** Evan found it the other way round. After a change to loudness, measure the same large fight both ways, about 6 decibels apart or more, and see that the limiter isn't on all the time.
- **What is shot at is heard too**, by the `hit` of its `Substance`, and a blow by hand by its `blow`. A new material that can be shot at needs one. Evan wants hits to have the same depth as the rest of the front, so a hit also has an `afar`: a low version for far away, where nothing above 1,300 hertz arrives. A kind with `afar` has its own places near, in the middle and afar, so that the near ones never crowd out the others.
- **A blow is heard when it lands.** Call `struck` in the tick that does the damage, and put the hit at the very beginning of the sound, without a swing before it. The layered `many` of a blow is only for large fights: `many_pace` says from how many blows a second.
- **Crowds sound like their people** by the `march` of the `Civilization`, a `CrowdLayer` for a few of them and one for a column. No clear metal in a march: Evan took the bronze of the Spear Guards for blows.
- **The drone itself stays in the background.** Evan found the first version, with rotors and much hiss, "a little much". Don't make up for a missing sound with more of it. Crackle is the exception: Evan wants more of that, and the player sets how much on the page Microphone of the settings. It must not get a rhythm.
- **`weight` says what survives.** It decides who gets a voice when there are too few, and what is still heard from far away: small things go first, then shots, and masses, explosions and alerts stay. Think of the player who is zoomed out before you raise one.
- **A new alert needs a good reason.** Each has a rhythm and a melody that no other has, a `rank` for when two come at once, and a `wait`. It should mean that the player may want to do something. Evan wants all of them to sound like weathered alarms from an unreliable speaker, so give it an entry in `art/shaper/rounds/` like the others.
- **What the player can't see isn't heard.** `SoundVoices` asks `Vision`, and `CrowdSounds` skips whoever isn't `is_seen`. Alerts are about the player's own things.
- **Put players on a side with `SoundMixer.put`**, and get the loudness from `SoundEar.loss`. They don't stand where things happen, because the drone hears by what is in view and not by how far away the camera is.
- **The files are stand-ins** that [art/sounds.py](../../art/sounds.py) makes. A better one takes the same file name. A loop must close without a click, and needs its loop points in the file.
- **Evan's own shaping goes on top**, one file in `art/shaper/rounds/` for each time that Evan was done in the [unit editor](../../editor/CLAUDE.md), and `art/sounds.py` applies them in turn. To bring in what Evan did there, follow [the unit-editor skill](../../.claude/skills/unit-editor/SKILL.md). The files come out as loud as before, less the `raised` that is also the `makeup` of the `SoundKind`, so change how loud a sound is in its data.
- **A machine that fills up before it shoots** has a second sound, the `build_up` of its `ShotLook`, made with `"as": "load"`. It gets louder and faster until the moment of the shot, and is as long as the `wind_up` (`FILL` in `stack.js`). Evan found the Grinder backwards when it ground after the shot.
- **A new gun is a recipe** in `units.json`, and lines in `game_sounds.json` for the drone, `close`, and `many` if a crowd of them shoots. Evan wants a crack and a boom, never a note that rings like a kettledrum, and great differences between guns.

## Testing

Without speakers, `--write-movie <file>.avi --fixed-fps 30` records what is heard, also in the cloud, and with `RenderingServer.render_loop_enabled = false` it doesn't draw. Look at the loudness of the buses (`AudioServer.get_bus_peak_volume_left_db`, and the right one) and of the file. Whether it is good to listen to, only Evan can say.
