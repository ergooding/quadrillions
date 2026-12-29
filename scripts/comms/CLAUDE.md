# Comms

Somebody talks to the player: a small sheet with a picture and one short line at a time. The tutorial uses it, on the map, at the landing and in the sector.

- **To say something, call `comms.say(speaker, lines)`.** During a run the HUD has one as `HUD.comms`. Other screens make a `CommsPanel` of their own. A new note takes the place of what is still being said.
- **A speaker is a file** in `resources/speakers/`, with a name and a picture in `IconArt`.
- **It never pauses the game or waits for a click.** Lines pass by, so nothing the player has to know may only be in one. What to do is a [`PlayerTask`](../ui/player_task.gd), and what just happened a message of the HUD.
- **Two or three lines, and each says one thing.** How to write them is under [Comms lines](../help/CLAUDE.md#comms-lines).
