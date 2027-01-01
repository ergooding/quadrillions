## Civilization — resource describing one of the peoples that the natives are: who fights for it,
## what it builds, and how it looks. A run has one, and wave schedules, territories and maps only
## say which roles they need. So every world can be home to any of them.
class_name Civilization
extends Resource

## What somebody does in an army.
enum Role { RUNNER, SOLDIER, SHOOTER, BOMBER, MEDIC, HEAVY, LEADER, THROWER, RAIDER, PIKEMAN, GIANT }

const ROLE_NAMES: Array[String] = [
	"Light troops", "Foot soldiers", "Shooters", "Fire carriers", "Medics", "Heavy troops",
	"War machines", "Throwers", "Raiders", "Pikemen", "Giants",
]
## Every one there is, from the earliest technology to the latest.
const ALL: Array[String] = [
	"res://resources/civilizations/city_states.tres",
	"res://resources/civilizations/kingdoms.tres",
	"res://resources/civilizations/industry.tres",
]

@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
## How it fights, and what helps against that. Shown before the player lands.
@export_multiline var tactics: String = ""
@export_multiline var answer: String = ""
## How large its waves are compared to others, because its people are stronger or weaker.
@export var numbers: float = 1.0
## Of its cloth and banners.
@export var color: Color = Color.WHITE
## One for every Role, in that order.
@export var people: Array[EnemyData] = []
## What a crowd of its people sounds like on the march, besides their voices: a few of them, and a
## whole column.
@export var march: Array[CrowdLayer] = []
## What its settlements are made of.
@export var buildings: Array[NativeBuildingData] = []
## What stands in the middle of a settlement.
@export var square: PackedScene = null


## The one that a seed picks, for runs that don't say which.
static func of_seed(run_seed: int) -> Civilization:
	return load(ALL[absi(hash([run_seed, "civilization"])) % ALL.size()]) as Civilization


func who(role: Role) -> EnemyData:
	return people[role]
