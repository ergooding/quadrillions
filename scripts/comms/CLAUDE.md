# Comms

Somebody talks to the player: a small sheet with a picture and one short line at a time. The tutorial uses it, on the map, at the landing and in the sector.

- **To say something, call `comms.say(speaker, lines)`.** During a run the HUD has one as `HUD.comms`. Other screens make a `CommsPanel` of their own. A new note takes the place of what is still being said.
- **For news that can wait, call `comms.add`.** It comes after what is being said now, and all of it is said, however many wait. If `say` cuts it off, it goes on afterwards. The end of a research does that.
- **A speaker is a file** in `resources/speakers/`, with a name, a picture in `IconArt`, a sound to begin with and a voice: short noises that chatter while the letters appear, silent between words. `CommsVoice` plays them. The opening is soft, because it isn't an [alert](../sound/CLAUDE.md). `art/sounds.py` makes both (`COMMS`).
- **It never pauses the game or waits for a click.** Lines pass by, so nothing the player has to know may only be in one. Whoever missed one can read it again with a click on the picture. What to do is a [`PlayerTask`](../ui/player_task.gd), and what just happened a message of the HUD.
- **Two or three lines, and each says one thing.** How to write them is under [Comms lines](../help/CLAUDE.md#comms-lines).
