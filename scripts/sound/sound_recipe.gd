## SoundRecipe — which sounds the game has and how they are mixed. The file is
## resources/sound_data/standard.tres. BattleSound and its parts read it.
class_name SoundRecipe
extends Resource

@export_group("Once")
## For shots whose ShotLook names none.
@export var shot: SoundKind = null
@export var landing: SoundKind = null
@export var explosion: SoundKind = null
## A native bursts, or something like that.
@export var burst: SoundKind = null
@export var small_death: SoundKind = null
## For natives with at least this weight, and for the player's units.
@export var large_death: SoundKind = null
@export var large_from: float = 3.0
@export var collapse: SoundKind = null
## Walls go down into the ground, or come up.
@export var lowering: SoundKind = null
## The feed changes over to somebody, or back.
@export var switch: SoundKind = null
## Each step through water, and through what lies on the ground after a fight, see Fluids.
@export var slosh: SoundKind = null
@export var goo: SoundKind = null
## It counts as one step for a body with so large a radius, and as more for a larger one.
@export var wet_radius: float = 0.3
## So many times as much for the step that goes into the water.
@export var plunge: float = 3.0
## So thick has it to lie on the ground, in cells. Fluids splash from Fluids.NUMBERS.stirred on.
@export var goo_from: float = 0.022

@export_group("Crowds")
@export var crowd_layers: Array[CrowdLayer] = []
## How many crowds are heard at once.
@export var most_crowds: int = 4
## Natives this close to each other are one crowd, in cells, from close by and from far away.
@export var crowd_width_near: float = 12.0
@export var crowd_width_far: float = 50.0
## What one that stands around at home counts, compared to one that is coming.
@export var idle_share: float = 0.15
## Decibels more for a crowd that fights, all of it.
@export var fury: float = 4.0

@export_group("Alerts")
@export var attack: SoundAlert = null
## The Town Hall is under attack.
@export var home_attack: SoundAlert = null
@export var breach: SoundAlert = null
@export var unit_lost: SoundAlert = null
@export var wave: SoundAlert = null
@export var fire: SoundAlert = null
## Decibels less for one about something that is in the middle of the view anyway.
@export var in_view_less: float = 5.0
## Decibels that everything else gives way by.
@export var duck: float = 11.0

@export_group("Microphone")
## Distance of the camera, in cells, up to which all of it is heard, and from which on nearly
## all detail is lost.
@export var near: float = 14.0
@export var far: float = 120.0
## The band that the microphone takes in, in hertz, near and far.
@export var lowest_near: float = 130.0
@export var lowest_far: float = 320.0
@export var highest_near: float = 10000.0
@export var highest_far: float = 1900.0
## How much it overdrives, near and far, from 0 to 1.
@export var drive_near: float = 0.0
@export var drive_far: float = 0.16
## So much more, if the player wants all of it.
@export var drive_more: float = 0.7
## The hiss of the antenna, in decibels, near and far, if the player wants all of it.
@export var radio: AudioStream = null
@export var radio_near: float = -46.0
@export var radio_far: float = -28.0
## Single snaps of the antenna. See Crackle.
@export var crackle: Array[AudioStream] = []
@export var crackle_loudness: float = -12.0
## How much quieter one can be than another, in decibels.
@export var crackle_uneven: float = 22.0
## How many in a second at most, close by, and how many times as many from far away.
@export var crackle_most: float = 40.0
@export var crackle_far: float = 1.8
## How many more in a second at most while the battle is as loud as it gets.
@export var crackle_most_in_fight: float = 45.0
## How fast the reception gets better and worse.
@export var crackle_drift: float = 0.8
## The battle is as loud as it gets at the first, and doesn't count below the second, in decibels.
@export var loud: float = -6.0
@export var quiet: float = -34.0
## How much something must matter to be heard from far away. See SoundKind.weight.
@export_range(0.0, 1.0) var needed_far: float = 0.6
## How many sounds at once, near and far.
@export var voices_near: int = 16
@export var voices_far: int = 6
## Everything from far away is this much quieter, in decibels.
@export var far_less: float = 2.0
## Decibels that the microphone adds to all of it.
@export var drone_gain: float = 5.0

@export_group("Direct feed")
## What is this close to the one that was clicked, in cells, is right there: clear and dry.
@export var feed_near: float = 5.0
## Up to here it is duller and has a little echo. This is also the crowd around the one.
@export var feed_reach: float = 14.0
## And up to here it rolls over from the rest of the front, with hardly more than its bass.
@export var feed_far: float = 45.0
## How fast it gets quieter with distance. With 2, what is far soon can't be heard.
@export var feed_falloff: float = 1.3
## The highest that is heard from the middle and from afar, in hertz, and how much of it is echo.
@export var middle_highest: float = 5500.0
@export var middle_echo: float = 0.16
@export var afar_highest: float = 1300.0
@export var afar_echo: float = 0.4
## So much louder, in decibels, is what a SoundKind has as close.
@export var close_louder: float = 11.0
@export var feed_voices: int = 20
## Others who are selected lose at most so many decibels, however far they are from the leader.
@export var feed_own_less: float = 8.0
## The blows of whoever is selected are so much louder, and the others that are heard so much
## quieter, in decibels.
@export var own_blows_louder: float = 11.0
@export var other_blows_less: float = 6.0
## The rest of the battle is so much quieter meanwhile, in decibels.
@export var feed_rest: float = 15.0
## So many giants that walk at once are several. See SoundSet.step_in_group.
@export var giants_from: int = 3
## Seconds it takes to change over.
@export var feed_time: float = 0.2
## What is always heard of a selected building that stands still and whose SoundSet names nothing.
@export var building: AudioStream = null
@export var own_loudness: float = -10.0

@export_group("Music")
## The pieces of a run, which take turns. See MusicTurns.
@export var music: Array[MusicPiece] = []
## How much is going on: every blow and death counts one, and in so many seconds a third is left.
@export var heat_lasts: float = 6.0
## It never gets more than this, so that a long fight is over as soon as a short one.
@export var heat_most: float = 24.0
## With so much of it there is a battle, until it falls below the second.
@export var battle_from: float = 14.0
@export var battle_until: float = 4.0
## A mood stays for at least so many seconds before a calmer one.
@export var mood_lasts: float = 10.0
## Seconds for a layer to come in and to go.
@export var layer_in: float = 2.5
@export var layer_out: float = 6.0
@export var music_loudness: float = -6.0
## Decibels that it gives way to an alert by.
@export var music_duck: float = 7.0

@export_group("Pause")
## All but the alerts are muffled: only what lies between so many hertz is left, and so many
## decibels are taken away.
@export var pause_lowest: float = 60.0
@export var pause_highest: float = 480.0
@export var pause_less: float = 5.0
