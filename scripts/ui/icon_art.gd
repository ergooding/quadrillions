## IconArt — more icons for UiArt, each written down as a list of rectangles. UiArt draws the
## older ones itself.
##
## Every part is "x y width height color", on a picture of 26 by 22 pixels, painted in
## order. The colors are in COLORS. With a ! behind the color the rectangle is flat, or else it
## is lit from the top left.
class_name IconArt
extends RefCounted

const COLORS: Dictionary = {
	"black": Color(0.06, 0.05, 0.07), "dark": Color(0.22, 0.20, 0.25), "steel": Color(0.58, 0.62, 0.70),
	"white": Color(0.93, 0.93, 0.90), "stone": Color(0.60, 0.57, 0.54), "wood": Color(0.58, 0.38, 0.20),
	"gold": Color(0.96, 0.77, 0.30), "red": Color(0.88, 0.20, 0.14), "orange": Color(1.0, 0.52, 0.12),
	"yellow": Color(1.0, 0.88, 0.40), "green": Color(0.32, 0.70, 0.36), "leaf": Color(0.16, 0.48, 0.34),
	"lime": Color(0.66, 0.95, 0.30), "blue": Color(0.30, 0.52, 0.90), "sky": Color(0.55, 0.82, 1.0),
	"violet": Color(0.58, 0.36, 0.78), "flesh": Color(0.72, 0.34, 0.40), "pink": Color(0.95, 0.62, 0.66),
	"teal": Color(0.30, 0.78, 0.70), "sand": Color(0.82, 0.70, 0.48),
}

## Pictures of things. They keep their colors on a key, where signs are printed in one.
const THINGS: Array[String] = [
	"habitat", "market", "laboratory", "trajectory_chapel", "masons_cloister", "launch_pad", "factory", "vehicles", "mortar", "gazer",
	"scatter_tower", "elevator", "strider", "forward_base", "citadel", "palace", "behemoth", "lobber", "mender", "stalker", "martyr",
	"marksman", "bulwark", "breaker", "warden", "grinder", "lure", "revenant", "impaler",
	"quarrier", "siegebreaker", "worldbreaker", "living_bastion", "walking_citadel", "ravager", "leviathan",
]

const PICTURES: Dictionary = {
	# Buildings
	"elevator": "14 2 9 21 stone; 14 2 9 2 green; 3 1 2 22 steel; 11 1 2 22 steel; 3 1 10 2 steel; 2 21 12 2 dark; 5 11 6 2 gold!; 5 13 6 1 dark; 7 8 2 3 violet; 7 6 2 2 pink; 7 4 2 1 white!; 6 5 4 1 white!; 7 16 2 3 white!",
	"habitat": "3 9 9 10 green; 14 9 9 10 green; 4 6 7 3 teal; 15 6 7 3 teal; 5 11 5 3 yellow!; 16 11 5 3 yellow!; 11 13 4 4 steel; 6 15 3 4 black!; 17 15 3 4 black!",
	"market": "3 10 20 9 wood; 2 5 4 5 red; 6 5 4 5 white; 10 5 4 5 red; 14 5 4 5 white; 18 5 5 5 red; 5 12 7 4 black!; 6 13 2 3 gold; 9 14 2 2 gold; 15 12 5 7 black!",
	"laboratory": "2 10 22 9 steel; 5 6 9 4 blue; 7 3 5 3 sky; 18 2 2 8 dark; 16 1 6 2 steel; 5 13 4 3 sky!; 11 13 4 3 sky!; 18 13 3 6 black!",
	"trajectory_chapel": "2 12 15 7 steel; 3 9 13 3 red; 5 7 9 2 red; 8 3 3 4 steel; 9 1 1 2 gold!; 4 14 2 4 sky!; 8 14 2 4 sky!; 12 14 2 4 sky!; 18 4 6 12 white; 19 6 4 8 red; 20 8 2 4 white!; 20 16 2 3 dark; 13 4 2 1 orange!; 16 6 1 1 orange!",
	"masons_cloister": "2 9 22 3 sand; 2 12 3 7 white; 8 12 2 7 white; 14 12 2 7 white; 21 12 3 7 white; 5 13 3 6 black!; 10 13 4 6 black!; 16 13 5 6 black!; 12 1 2 8 steel; 4 1 16 2 gold!; 5 3 1 3 dark; 3 5 5 3 stone; 17 3 3 3 dark",
	"kneeling_walls": "2 6 5 13 stone; 18 6 5 13 stone; 2 6 5 1 white!; 18 6 5 1 white!; 7 16 11 3 steel; 7 16 11 1 white!; 11 4 3 6 lime!; 9 10 7 2 lime!; 11 12 3 2 lime!; 2 19 21 2 dark",
	"lower": "4 14 17 5 stone; 4 14 17 1 white!; 11 2 3 6 lime!; 8 8 9 2 lime!; 10 10 5 2 lime!; 2 19 21 2 dark",
	"lower_joined": "1 14 24 5 stone; 1 14 24 1 white!; 8 14 1 5 dark; 17 14 1 5 dark; 11 4 3 4 lime!; 10 8 5 2 lime!; 11 10 3 2 lime!; 19 4 3 4 lime!; 18 8 5 2 lime!; 19 10 3 2 lime!; 1 19 24 2 dark",
	"raise_joined": "1 11 24 8 stone; 1 11 24 1 white!; 8 11 1 8 dark; 17 11 1 8 dark; 11 6 3 4 gold!; 10 4 5 2 gold!; 11 2 3 2 gold!; 19 6 3 4 gold!; 18 4 5 2 gold!; 19 2 3 2 gold!; 1 19 24 2 dark",
	"raise": "4 11 17 8 stone; 4 11 17 1 white!; 11 5 3 5 gold!; 8 3 9 2 gold!; 10 1 5 2 gold!; 2 19 21 2 dark",
	"counterweights": "5 2 16 2 steel; 6 4 1 8 dark; 19 4 1 5 dark; 3 12 7 7 stone; 3 12 7 1 white!; 16 9 7 3 gold!; 12 12 2 7 lime!; 11 13 4 1 lime!",
	"launch_pad": "2 16 22 3 dark; 4 15 18 1 gold!; 10 4 6 11 white; 11 1 4 3 red; 8 11 2 4 red; 16 11 2 4 red; 12 6 2 2 sky!; 20 3 2 13 steel; 16 5 4 1 steel!; 16 10 4 1 steel!",
	"factory": "2 10 22 9 steel; 2 7 5 3 dark; 9 7 5 3 dark; 16 7 5 3 dark; 19 0 4 8 steel; 19 1 4 1 orange!; 4 13 6 6 black!; 5 14 4 4 flesh; 6 15 2 2 pink!; 13 13 8 6 dark; 14 14 6 1 orange!; 14 16 6 1 orange!",
	"vehicles": "3 8 17 7 steel; 6 4 8 5 flesh; 8 5 3 2 pink!; 14 5 9 2 dark; 4 10 3 2 sky!; 3 14 6 6 dark; 14 14 6 6 dark; 5 16 2 2 steel!; 16 16 2 2 steel!",
	"mortar": "4 18 18 4 steel; 7 11 12 7 flesh; 11 12 4 5 black!; 4 11 4 4 blue; 18 11 4 4 blue; 11 6 5 5 red; 11 7 5 1 pink!; 11 9 5 1 pink!; 14 1 8 6 flesh; 18 2 2 2 white!; 19 2 1 1 black!; 5 3 5 2 flesh; 5 1 1 2 white!; 8 2 1 1 white!; 10 0 4 5 gold; 11 0 2 1 red!",
	"gazer": "9 14 8 5 stone; 5 2 16 12 steel; 3 5 20 6 steel; 7 4 12 8 white!; 5 6 16 4 white!; 9 4 8 8 lime!; 10 5 6 6 black!; 12 5 2 2 steel!; 10 8 2 2 steel!; 14 8 2 2 steel!; 5 2 16 2 dark; 3 11 3 2 gold!; 20 11 3 2 gold!",
	"scatter_tower": "7 1 10 3 sand; 5 3 14 9 sand; 4 5 16 4 sand; 6 12 12 3 sand; 7 7 3 3 black!; 14 7 3 3 black!; 8 8 1 1 sky!; 11 10 2 3 black!; 6 15 2 4 white; 9 15 1 2 white; 14 15 1 2 white; 16 15 2 4 white; 8 17 3 4 steel; 13 17 3 4 steel; 8 21 3 2 orange!; 13 21 3 2 orange!",
	"forward_base": "3 11 15 8 steel; 3 9 15 2 dark; 8 13 5 6 black!; 4 13 3 2 sky!; 14 13 3 2 sky!; 20 2 2 17 white; 13 3 7 5 teal; 1 17 4 2 sand; 1 15 3 2 sand",
	"citadel": "3 8 20 11 steel; 1 4 6 15 steel; 19 4 6 15 steel; 9 3 8 6 steel; 1 2 2 2 steel; 5 2 2 2 steel; 19 2 2 2 steel; 23 2 2 2 steel; 11 13 4 6 black!; 11 5 4 2 red!; 3 8 2 3 black!; 21 8 2 3 black!",
	"palace": "2 10 22 9 pink; 4 6 4 4 gold; 18 6 4 4 gold; 9 4 8 6 white; 12 1 2 3 gold; 5 12 2 7 white; 9 12 2 7 white; 15 12 2 7 white; 19 12 2 7 white; 12 13 2 6 black!",
	"siegebreaker": "3 8 15 6 steel; 4 14 3 5 flesh; 14 14 3 5 flesh; 8 4 8 5 dark; 13 4 12 4 steel; 23 3 3 6 sand; 5 10 2 2 sky!; 8 10 2 2 sky!; 4 13 11 1 sand",
	"worldbreaker": "2 9 14 6 steel; 3 15 4 4 flesh; 12 15 4 4 flesh; 5 3 11 7 flesh; 7 5 4 3 orange!; 12 1 11 7 steel; 22 0 4 9 sand; 25 2 1 5 orange!; 3 11 2 2 sky!; 6 11 2 2 sky!; 2 14 13 1 sand",
	"living_bastion": "4 6 18 9 steel; 2 4 5 9 steel; 19 4 5 9 steel; 4 15 4 4 flesh; 18 15 4 4 flesh; 10 2 6 5 orange!; 8 8 2 2 sky!; 12 8 2 2 sky!; 16 8 2 2 sky!; 8 12 10 2 sand",
	"walking_citadel": "3 8 20 8 steel; 1 3 5 11 steel; 20 3 5 11 steel; 7 4 12 5 steel; 1 1 2 2 steel; 4 1 2 2 steel; 20 1 2 2 steel; 23 1 2 2 steel; 11 0 4 4 orange!; 3 16 4 3 flesh; 11 16 4 3 flesh; 19 16 4 3 flesh; 8 10 10 1 sky!; 7 13 12 2 sand",
	"ravager": "6 6 15 8 flesh; 2 8 6 5 flesh; 1 11 6 2 sand; 3 8 2 2 sky!; 5 14 2 5 sand; 11 14 2 5 sand; 18 14 2 5 sand; 9 3 2 4 sand; 13 2 2 5 sand; 17 3 2 4 sand; 21 8 4 2 flesh",
	"leviathan": "6 7 16 8 flesh; 1 6 8 7 flesh; 0 10 8 3 sand; 2 7 2 2 sky!; 5 7 2 2 sky!; 4 15 3 4 sand; 11 15 3 4 sand; 18 15 3 4 sand; 8 1 2 7 sand; 12 0 2 8 sand; 16 0 2 8 sand; 20 2 2 6 sand; 12 9 5 3 orange!; 22 9 4 2 flesh",
	# Units
	"marksman": "9 6 7 9 teal; 10 2 5 5 flesh; 13 3 2 1 sky!; 9 15 2 5 dark; 13 15 2 5 dark; 14 7 12 2 dark; 7 8 7 3 steel; 23 6 2 1 yellow!",
	"bulwark": "2 4 10 14 steel; 14 4 10 14 steel; 3 5 8 2 blue; 15 5 8 2 blue; 12 3 2 16 sand; 5 18 3 3 dark; 18 18 3 3 dark; 11 7 4 1 sky!; 4 9 6 1 white!; 16 9 6 1 white!",
	"breaker": "7 8 10 8 red; 10 3 6 5 flesh; 11 5 4 1 sky!; 7 16 3 4 dark; 14 16 3 4 dark; 18 4 2 14 steel; 14 1 10 5 steel; 14 1 2 5 red; 22 1 2 5 red; 4 9 3 5 flesh",
	"warden": "10 8 8 8 gold; 12 3 5 5 flesh; 12 3 5 2 steel; 13 5 4 1 sky!; 10 16 3 4 dark; 15 16 3 4 dark; 3 5 8 13 wood; 3 5 8 2 steel; 3 16 8 2 steel; 6 10 2 3 white!; 18 8 3 3 flesh; 20 1 2 9 steel; 20 1 1 9 white!",
	"grinder": "6 9 14 8 leaf; 7 1 12 2 steel; 8 3 10 2 steel; 10 5 6 3 steel; 9 1 3 1 flesh; 14 0 3 2 pink; 1 8 6 9 wood; 7 17 4 3 dark; 15 17 4 3 dark; 13 10 9 5 steel; 21 9 3 7 dark; 23 11 1 3 orange!; 8 10 3 3 red",
	"lure": "9 9 6 7 orange; 10 5 5 4 flesh; 11 6 3 1 sky!; 9 16 2 4 dark; 13 16 2 4 dark; 5 9 4 6 red; 3 2 6 2 steel; 4 4 5 3 steel; 6 7 2 3 steel; 19 5 2 6 yellow!; 22 3 2 10 yellow!; 1 1 9 2 yellow!",
	"revenant": "8 7 9 9 red; 10 2 6 5 flesh; 11 4 4 1 red!; 11 9 4 4 orange!; 8 16 3 4 dark; 14 16 3 4 dark; 4 8 4 3 flesh; 17 8 4 3 flesh; 2 11 2 6 sand; 5 11 1 6 sand; 20 11 1 6 sand; 22 11 2 6 sand; 7 1 2 4 sand; 17 1 2 4 sand",
	"impaler": "3 11 16 5 steel; 5 7 6 4 flesh; 4 15 6 5 dark; 13 15 6 5 dark; 6 17 2 2 steel!; 15 17 2 2 steel!; 8 5 15 2 blue; 8 9 15 2 blue; 6 7 17 2 white!; 23 6 3 4 white!; 26 7 2 2 white!",
	"quarrier": "8 9 8 7 blue; 9 4 6 5 sand; 8 2 8 3 steel; 13 6 1 1 black!; 9 16 2 3 dark; 13 16 2 3 dark; 16 10 3 2 blue; 19 4 1 10 wood; 16 2 7 2 steel; 15 4 2 1 steel!; 22 4 2 1 steel!; 1 13 6 6 stone; 3 11 4 2 stone",
	"strider": "6 5 12 7 orange; 8 7 8 2 sky!; 17 4 6 3 steel; 21 5 3 1 sky!; 2 6 4 4 flesh; 1 10 3 6 flesh; 0 16 1 3 sand; 2 16 1 3 sand; 4 16 1 3 sand; 7 12 3 4 steel; 5 16 3 6 steel; 15 12 3 4 steel; 17 16 3 6 steel; 4 21 5 2 dark; 16 21 5 2 dark",
	"behemoth": "4 4 18 11 violet; 2 7 4 10 flesh; 20 7 4 10 flesh; 9 1 8 5 flesh; 10 3 2 1 gold!; 14 3 2 1 gold!; 6 15 5 4 dark; 15 15 5 4 dark; 7 7 12 2 sand; 7 10 12 2 sand",
	"lobber": "7 8 10 8 green; 9 4 6 5 lime; 10 6 1 1 black!; 13 6 1 1 black!; 6 16 3 3 dark; 15 16 3 3 dark; 18 4 2 6 green; 19 1 5 4 lime",
	"mender": "9 7 8 9 teal; 10 3 6 5 white; 11 5 1 1 black!; 14 5 1 1 black!; 9 16 2 3 dark; 15 16 2 3 dark; 20 5 2 8 red!; 17 8 8 2 red!",
	"stalker": "8 6 9 5 blue; 14 2 5 5 blue; 17 4 1 1 gold!; 6 10 2 9 dark; 10 11 2 8 dark; 15 11 2 8 dark; 19 7 5 1 white!; 18 9 6 1 white!; 17 11 6 1 white!",
	"martyr": "8 7 10 9 orange; 10 3 6 5 pink; 11 5 1 1 black!; 14 5 1 1 black!; 10 9 6 5 yellow!; 9 16 3 3 dark; 14 16 3 3 dark; 4 5 2 2 red!; 20 4 2 2 red!; 3 11 2 2 red!; 21 12 2 2 red!",
	# How long something takes
	"time": "8 2 10 2 gold; 5 4 16 14 gold; 8 18 10 2 gold; 7 5 12 12 white!; 12 7 2 5 black!; 12 11 5 2 black!; 11 0 4 2 gold",
	"call_wave": "4 4 2 14 red!; 6 6 2 10 red!; 8 8 2 6 red!; 10 10 2 2 red!; 14 4 2 14 red!; 16 6 2 10 red!; 18 8 2 6 red!; 20 10 2 2 red!",
	# Not to be had yet
	"lock": "9 2 8 2 steel; 7 4 3 7 steel; 16 4 3 7 steel; 5 10 16 10 gold; 11 13 4 3 black!; 12 15 2 3 black!",
	# What buildings can be told
	"repair": "4 14 4 4 steel; 7 11 4 4 steel; 10 8 4 4 steel; 13 5 4 4 steel; 15 1 4 5 steel; 19 5 4 4 steel; 17 3 4 3 black!; 3 3 2 6 green!; 1 5 6 2 green!",
	"rally": "7 2 2 17 white; 9 3 11 7 green; 20 5 2 3 green; 4 18 8 2 stone",
	"patrol": "5 6 13 2 lime!; 17 3 2 8 lime!; 19 5 2 4 lime!; 8 15 13 2 lime!; 7 12 2 8 lime!; 5 14 2 4 lime!",
	"shield_wall": "2 5 6 12 steel; 10 5 6 12 steel; 18 5 6 12 steel; 3 6 4 2 white!; 11 6 4 2 white!; 19 6 4 2 white!; 4 9 2 5 gold!; 12 9 2 5 gold!; 20 9 2 5 gold!; 2 19 22 2 dark",
	"dig_in": "8 2 10 3 steel; 8 16 10 3 steel; 5 5 3 11 steel; 18 5 3 11 steel; 11 9 4 4 lime!; 1 9 3 3 red!; 22 9 3 3 red!",
	"turn": "3 9 20 3 lime!; 12 2 3 17 steel; 4 15 6 2 gold!; 4 13 2 2 gold!; 17 4 6 2 gold!; 21 6 2 2 gold!",
	"aim": "12 1 2 6 red!; 12 14 2 6 red!; 3 10 7 2 red!; 16 10 7 2 red!; 8 5 10 1 white!; 8 16 10 1 white!; 7 6 1 10 white!; 18 6 1 10 white!; 12 10 2 2 gold!",
	"heavy_shot": "4 8 9 9 dark; 6 10 3 3 steel!; 14 11 3 3 orange!; 17 5 3 13 red!; 14 8 9 3 red!; 20 11 3 3 orange!; 16 7 5 5 yellow!",
	"fast_shot": "3 4 12 3 gold; 14 3 4 5 steel; 6 10 12 3 gold; 17 9 4 5 steel; 3 16 12 3 gold; 14 15 4 5 steel; 1 5 1 1 white!; 3 11 2 1 white!; 1 17 1 1 white!",
	"far_shot": "2 12 5 7 stone; 1 10 7 2 stone; 8 10 2 2 yellow!; 11 8 2 2 yellow!; 14 7 2 2 yellow!; 17 8 2 2 yellow!; 19 10 6 2 green!; 21 8 2 6 green!; 20 14 4 1 green!",
	"government": "3 17 20 3 stone; 5 8 3 9 white; 10 8 3 9 white; 14 8 3 9 white; 19 8 3 9 white; 4 6 18 2 stone; 8 4 10 2 stone; 11 2 4 2 gold",
	"orbit_up": "11 4 5 11 white; 12 1 3 3 red; 9 11 2 4 red; 16 11 2 4 red; 12 15 3 5 orange!; 4 5 2 9 green!; 2 7 6 2 green!; 3 6 4 1 green!",
	"orbit_repeat": "11 6 4 8 white; 12 3 2 3 red; 9 11 2 4 red; 15 11 2 4 red; 12 14 2 3 orange!; 5 2 14 2 green!; 3 4 2 11 green!; 1 12 6 1 green!; 2 13 4 1 green!; 21 6 2 11 green!; 7 17 14 2 green!; 19 7 6 1 green!; 20 6 4 1 green!",
	"orbit_repeat_down": "9 10 8 6 wood; 12 10 2 6 dark; 8 5 10 2 red; 7 7 2 1 red; 17 7 2 1 red; 9 8 1 2 white!; 16 8 1 2 white!; 5 2 14 2 gold!; 3 4 2 11 gold!; 1 12 6 1 gold!; 2 13 4 1 gold!; 21 6 2 11 gold!; 7 17 14 2 gold!; 19 7 6 1 gold!; 20 6 4 1 gold!",
	"orbit_down": "10 9 7 7 wood; 8 2 11 3 red; 6 5 3 2 red; 18 5 3 2 red; 8 7 2 2 white!; 17 7 2 2 white!; 22 6 2 9 gold!; 20 11 6 2 gold!; 21 13 4 1 gold!",
	# The shapes to draw walls in
	"from_center": "11 16 4 4 gold!; 12 12 2 2 lime!; 12 8 2 2 lime!; 10 7 6 1 lime!; 11 6 4 1 lime!; 12 5 2 1 lime!; 11 1 4 2 white!; 4 2 5 2 stone; 17 2 5 2 stone; 2 5 3 4 stone; 21 5 3 4 stone",
	"from_edge": "11 1 4 4 gold!; 12 7 2 2 lime!; 12 11 2 2 lime!; 10 13 6 1 lime!; 11 14 4 1 lime!; 12 15 2 1 lime!; 4 2 5 2 stone; 17 2 5 2 stone; 2 5 3 4 stone; 21 5 3 4 stone; 12 18 2 2 white!",
	"line": "3 16 4 4 stone; 7 13 4 4 stone; 11 10 4 4 stone; 15 7 4 4 stone; 19 4 4 4 stone",
	"circle": "10 1 6 4 stone; 5 3 5 4 stone; 16 3 5 4 stone; 3 7 4 8 stone; 19 7 4 8 stone; 5 15 5 4 stone; 16 15 5 4 stone; 10 17 6 4 stone; 12 10 2 2 gold!",
	"part_circle": "10 1 6 4 stone; 5 3 5 4 stone; 16 3 5 4 stone; 3 7 4 8 stone; 19 7 4 8 stone; 12 14 2 2 gold!",
	# Upgrades of units
	"unit_upgrades": "11 2 4 3 lime!; 9 5 8 3 lime!; 7 8 12 2 lime!; 11 10 4 4 lime!; 4 16 7 4 flesh; 15 16 7 4 steel; 11 17 4 2 black!",
	"boots": "9 3 5 11 steel; 9 14 11 5 steel; 9 5 5 2 red; 9 9 5 2 red; 9 19 11 2 dark; 2 6 5 1 white!; 1 10 6 1 white!; 3 14 4 1 white!",
	"eye": "4 8 18 6 white; 7 6 12 10 white; 10 6 6 10 blue; 12 9 2 4 black!; 14 8 1 1 white!; 2 10 2 2 flesh; 22 10 2 2 flesh",
	"heart": "4 5 8 7 red; 14 5 8 7 red; 6 10 14 5 red; 9 15 8 3 red; 12 18 2 2 red; 12 7 2 8 white!; 9 10 8 2 white!",
	"plate": "4 4 18 5 sand; 5 9 16 5 sand; 7 14 12 4 sand; 10 18 6 3 sand; 12 4 2 16 dark!; 5 8 16 1 dark!; 7 13 12 1 dark!",
	"spikes": "3 14 20 6 steel; 5 8 3 6 sand; 6 4 1 4 sand; 11 6 4 8 sand; 12 2 2 4 sand; 18 8 3 6 sand; 19 4 1 4 sand; 3 17 20 1 white!",
	"blast": "8 7 10 9 orange!; 10 5 6 13 yellow!; 12 9 3 4 white!; 12 1 2 3 orange!; 3 10 4 2 orange!; 19 10 4 2 orange!; 5 4 2 2 red!; 19 4 2 2 red!; 5 17 2 2 red!; 19 17 2 2 red!; 12 19 2 2 orange!",
	# Technologies
	"fortification": "4 6 18 13 stone; 4 3 4 3 stone; 11 3 4 3 stone; 18 3 4 3 stone; 11 12 4 7 black!; 7 9 2 4 black!; 17 9 2 4 black!",
	"flesh": "6 4 8 7 flesh; 13 4 8 7 flesh; 7 9 13 5 flesh; 9 13 9 3 flesh; 11 16 5 2 flesh; 8 6 3 2 pink!; 13 6 1 9 black!; 11 8 5 1 black!; 11 12 5 1 black!",
	"settlement": "3 10 9 9 sand; 4 7 7 3 red; 14 6 9 13 sand; 15 3 7 3 red; 6 14 3 5 black!; 17 13 3 6 black!; 17 8 3 3 yellow!",
	"dressed_stone": "2 5 9 5 stone; 13 5 9 5 stone; 6 12 11 5 stone; 2 12 3 5 stone; 18 12 4 5 stone; 2 5 9 1 white!; 13 5 9 1 white!; 6 12 11 1 white!",
	"buttresses": "8 3 8 17 stone; 8 3 8 2 white!; 5 9 3 11 stone; 2 14 3 6 stone; 16 9 3 11 stone; 19 14 3 6 stone; 11 8 2 6 dark",
	"steel_core": "2 4 5 16 stone; 17 4 5 16 stone; 7 4 10 16 steel; 9 6 2 12 white!; 13 6 2 12 blue; 2 4 20 2 white!",
	"heavy_loads": "2 13 6 7 gold; 3 9 4 4 steel; 4 7 2 2 steel; 10 9 7 11 gold; 11 4 5 5 red; 12 1 3 3 red; 18 13 6 7 gold; 19 9 4 4 steel; 20 7 2 2 steel; 1 20 24 2 wood",
	"quick_loaders": "4 4 14 14 dark; 9 1 4 4 gold!; 15 7 4 4 gold!; 9 15 4 4 gold!; 3 7 4 4 gold!; 9 9 4 4 steel; 20 3 4 2 white!; 21 8 4 2 white!; 21 13 4 2 white!",
	"long_barrels": "1 13 7 7 stone; 4 10 6 4 steel; 9 9 14 3 steel; 22 8 2 5 dark; 9 9 14 1 white!; 3 15 3 3 black!; 13 3 2 2 yellow!; 17 3 2 2 yellow!; 21 3 2 2 yellow!",
	"tungsten_cores": "2 8 9 6 gold; 11 9 6 4 steel; 17 10 3 2 white!; 16 2 4 6 sand; 16 14 4 6 sand; 20 8 1 1 orange!; 21 6 2 1 orange!; 21 13 2 1 orange!; 22 10 3 1 white!; 2 8 9 1 white!",
	"ballistics": "10 7 6 12 gold; 10 4 6 3 steel; 11 2 4 2 steel; 12 0 2 2 steel; 9 17 8 2 gold; 3 8 4 1 white!; 2 11 5 1 white!; 3 14 4 1 white!",
	"rotary_barrels": "8 2 10 18 dark; 4 6 18 10 dark; 11 3 4 4 steel; 17 6 4 4 steel; 17 12 4 4 steel; 11 15 4 4 steel; 5 12 4 4 steel; 5 6 4 4 steel; 12 4 2 2 black!; 18 7 2 2 black!; 18 13 2 2 black!; 12 16 2 2 black!; 6 13 2 2 black!; 6 7 2 2 black!; 11 9 4 4 lime!",
	"siegecraft": "8 8 10 10 dark; 10 6 6 2 dark; 12 3 2 3 wood; 14 1 3 3 orange!; 10 10 3 3 steel!; 3 4 3 2 red!; 21 5 3 2 red!; 2 15 3 2 red!; 21 16 3 2 red!",
	"incendiaries": "9 6 8 13 orange!; 7 10 12 8 orange!; 11 2 3 5 orange!; 16 4 2 4 orange!; 10 11 6 8 yellow!; 12 8 2 4 yellow!; 11 15 4 4 white!",
	"frost_cartridges": "12 2 2 18 sky!; 4 10 18 2 sky!; 6 4 3 3 white!; 17 4 3 3 white!; 6 15 3 3 white!; 17 15 3 3 white!; 9 7 2 2 sky!; 15 7 2 2 sky!; 9 13 2 2 sky!; 15 13 2 2 sky!; 11 9 4 4 white!",
	"leyden_jars": "14 1 6 3 yellow!; 12 4 6 3 yellow!; 9 7 7 3 yellow!; 7 10 11 2 white!; 13 12 5 3 yellow!; 11 15 5 3 yellow!; 9 18 4 3 yellow!; 3 6 2 2 violet!; 21 13 2 2 violet!; 5 16 2 2 violet!",
	"tainted_loads": "10 2 6 2 wood; 11 4 4 4 white; 8 8 10 3 green; 6 11 14 8 green; 8 12 10 5 lime!; 10 13 3 2 black!; 14 13 3 2 black!; 12 16 3 2 black!; 19 3 2 2 lime!; 21 6 2 2 lime!; 4 5 2 2 lime!",
	"no_element": "4 3 16 2 stone; 4 17 16 2 stone; 4 5 2 12 stone; 18 5 2 12 stone; 6 15 2 2 red!; 8 13 2 2 red!; 10 11 2 2 red!; 12 9 2 2 red!; 14 7 2 2 red!; 16 5 2 2 red!",
	"elements": "3 3 9 8 orange!; 5 5 5 5 yellow!; 14 3 9 8 blue; 17 4 3 6 white!; 15 6 7 2 white!; 3 12 9 8 violet; 7 12 3 4 yellow!; 5 15 3 4 yellow!; 14 12 9 8 leaf; 16 14 5 4 lime!",
	"rangefinding": "3 8 13 6 dark; 16 6 6 10 steel; 1 9 2 4 steel; 18 8 3 6 sky!; 8 14 2 6 wood; 5 18 8 1 wood!; 7 5 5 3 gold",
	"grafting": "3 8 9 7 flesh; 14 8 9 7 violet; 12 7 2 9 pink; 10 8 6 1 black!; 10 11 6 1 black!; 10 14 6 1 black!; 18 1 2 7 steel!",
	"symbiosis": "3 4 11 11 teal; 12 8 11 11 violet; 12 8 2 7 white!; 6 7 2 2 black!; 18 13 2 2 black!",
	"musculature": "4 11 7 7 flesh; 9 7 10 8 flesh; 17 3 5 8 flesh; 18 1 5 3 pink; 11 5 6 3 flesh; 11 7 4 2 pink!; 5 15 5 3 dark",
	"quickening": "13 1 6 3 yellow!; 11 4 6 3 yellow!; 9 7 6 3 yellow!; 9 10 9 2 yellow!; 13 12 4 3 yellow!; 11 15 4 3 yellow!; 9 18 3 2 yellow!; 3 6 4 1 flesh!; 2 10 5 1 flesh!; 3 14 4 1 flesh!",
	"supply_lines": "2 12 9 7 wood; 13 12 9 7 wood; 7 5 9 7 wood; 5 12 2 7 gold!; 16 12 2 7 gold!; 10 5 2 7 gold!; 19 2 5 2 green!; 21 0 1 6 green!",
	"commerce": "4 13 8 3 gold; 4 16 8 3 gold; 4 10 8 3 gold; 14 16 8 3 gold; 14 13 8 3 gold; 15 6 6 2 green!; 17 2 2 9 green!; 16 4 4 1 green!",
	"prefabrication": "3 11 8 8 steel; 12 11 8 8 steel; 7 3 8 7 steel; 5 13 4 3 sky!; 14 13 4 3 sky!; 9 5 4 3 sky!; 21 2 2 9 gold; 15 1 8 2 gold",
	"trade": "12 2 2 15 steel; 4 4 18 2 gold; 8 17 10 2 steel; 4 6 1 5 dark; 9 6 1 5 dark; 16 6 1 3 dark; 21 6 1 3 dark; 2 11 10 2 gold; 14 9 10 2 gold; 4 8 5 3 wood; 16 6 5 3 yellow!; 17 4 3 2 yellow!",
	"gathering": "6 6 14 3 steel; 3 8 5 3 steel; 18 8 5 3 steel; 12 9 3 12 wood; 1 15 9 6 stone; 17 15 8 6 stone; 2 15 7 1 white!; 18 15 6 1 white!",
	"deep_extraction": "2 14 22 6 stone; 10 1 6 6 steel; 11 7 4 3 gold; 11 10 4 3 steel; 12 13 2 5 steel; 4 16 3 2 gold!; 18 15 3 2 gold!; 8 18 2 1 gold!",
	# People
	"quartermaster": "3 1 14 21 dark; 5 0 10 3 dark; 6 4 8 9 black!; 7 5 6 7 flesh; 8 7 2 2 yellow!; 11 7 1 1 black!; 12 8 1 2 pink; 8 10 5 1 black!; 9 10 1 1 white!; 11 10 1 1 white!; 5 13 10 2 violet; 9 13 2 9 gold!; 15 9 9 11 wood; 16 10 7 9 white; 17 12 5 1 dark!; 17 14 4 1 dark!; 17 16 5 1 dark!; 14 14 3 4 steel; 22 5 1 7 sand!",
	# Decrees
	"rationing": "4 12 18 6 steel; 6 10 14 2 sand; 7 8 5 2 sand; 13 9 4 1 green!; 12 2 2 8 red!; 3 4 2 6 white!; 21 4 2 6 white!",
	"martial_law": "5 4 16 6 green; 3 9 20 3 green; 8 12 10 6 sand; 9 13 2 1 black!; 14 13 2 1 black!; 11 5 4 4 gold",
	"forced_labor": "3 9 6 6 steel; 5 11 2 2 black!; 17 9 6 6 steel; 19 11 2 2 black!; 9 11 3 2 dark; 12 10 3 4 dark; 15 11 2 2 dark; 10 2 6 5 wood; 12 7 2 2 wood!",
	"flesh_tithe": "4 11 18 7 wood; 6 13 14 3 dark!; 8 5 10 6 flesh; 10 3 6 3 pink; 12 5 1 5 black!; 10 7 5 1 black!",
	"levy": "6 8 14 11 sand; 9 5 8 3 sand; 8 3 10 2 sand; 11 10 4 1 gold!; 10 11 2 2 gold!; 11 13 4 1 gold!; 14 14 2 2 gold!; 11 16 4 1 gold!; 12 9 1 9 gold!",
	"militia": "3 9 5 7 violet; 10 7 6 9 violet; 18 9 5 7 violet; 4 6 3 3 flesh; 11 3 4 4 flesh; 19 6 3 3 flesh; 10 16 6 3 dark; 3 16 5 3 dark; 18 16 5 3 dark; 12 5 2 1 gold!",
}


static func has(id: String) -> bool:
	return PICTURES.has(id)


static func paint(image: Image, id: String) -> void:
	for part: String in PICTURES[id].split("; "):
		var numbers := part.split(" ")
		var rect := Rect2i(
			numbers[0].to_int(), numbers[1].to_int(), numbers[2].to_int(), numbers[3].to_int()
		)
		var is_flat := numbers[4].ends_with("!")
		var color: Color = COLORS[numbers[4].trim_suffix("!")]
		if is_flat:
			UiArt.fill(image, rect, color)
		else:
			UiArt.block(image, rect, color)
