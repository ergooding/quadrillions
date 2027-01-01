## EntityData — what the data files of buildings, units, enemies and scattered things have
## in common.
## What a type can do is the sum of its abilities.
class_name EntityData
extends Resource

## Unique string identifier, e.g. "town_hall" or "mauler".
@export var id: String = ""

## Human-readable name shown in the HUD.
@export var display_name: String = ""

## One or two short sentences for the HUD.
@export_multiline var description: String = ""

## Who they are and where they come from, a few sentences for the Handbook. It changes nothing
## in the game.
@export_multiline var story: String = ""

## Name of its icon in UiArt, if that isn't the id.
@export var icon: String = ""

## Only to overrule what its model shows, with the reason beside it in DECISIONS.md. Scattered things
## and whatever else has no model of its own name theirs here. Ask made_of, never this.
@export var material: Substance = null
var _made_of: Substance = null

## Letter that presses its button. It only works while that button shows, so it must
## differ from the others on the same page. See scripts/ui/CLAUDE.md.
@export var hotkey: String = ""

## What it sounds like, or null for what is usual. See scripts/sound/CLAUDE.md.
@export var sound: SoundSet = null

## What one costs, as resource id -> amount, e.g. {"money": 30}. Any mix of the
## ids in Economy works, except supplies. Empty = free.
@export var cost: Dictionary = {}

## The technology that must be known before it can be built, trained or upgraded to, or null.
@export var needs_tech: TechData = null
## The level that the Town Hall must have for that, and a building that must stand, or null.
@export var needs_level: int = 0
@export var needs_building: BuildingData = null

@export var max_health: float = 50.0

## How much fluid is in one, for each of a squad: 1 for somebody small, up to 10 for the largest, and
## 0 for what has none. It sprays when they are hit and spurts when they die, see Fluids. CombatTables
## sets it, from the size unless the row has a number.
@export var fluids: int = 0

## How many Gun Towers one is worth, all of a squad together, or 0 for what has no size. And whether
## one alone can break a wall. CombatTables sets both, from the size and the job.
var worth: float = 0.0
var breaks_walls: bool = false
## What one does in a fight, which says who is good against whom. CombatTables sets it. NONE is for
## whoever doesn't take part in that, such as buildings.
enum Role { NONE, SWARM, SHOCK, LINE, SHOOTER, SIEGE }
const ROLE_NAMES: Array[String] = ["", "swarms", "shock", "line", "shooters", "siege"]
## From this worth on, somebody also counts as large.
const LARGE_FROM: float = 1.0
var role: Role = Role.NONE
## How many cells wide a gap between buildings must be for a local, and how wide it likes one to be.
## From its size too.
var needs_gap: int = 1
var likes_gap: int = 1

## Its model, made by the scripts in art/. Without one, a building gets a stand-in with its
## icon, and everything else a capsule.
@export var model: PackedScene = null

## The color of its stand-in, and of the parts of a model that take it. The height is in
## world units.
@export var color: Color = Color.WHITE
@export var height: float = 1.0

## How much larger than its model a unit or enemy is. Its height, radius and stride must fit.
@export var size: float = 1.0

## How far a unit or enemy gets with one round of its walk, in world units. It must fit the
## model, or its feet slide. The script in art/ says how much it is
## at size 1.
@export var stride: float = 1.0

## How a unit or enemy dies, or null for what is usual for its size. See DeathLook.
@export var death: DeathLook = null

## What it can do, at most one of each kind. Empty = nothing, like a wall.
@export var abilities: Array[Ability] = []


## What it is made of, which its model decides. See MadeOf.
func made_of() -> Substance:
	if _made_of == null:
		_made_of = material if material != null else MadeOf.of(model, _can_live())
	return _made_of


## True for whoever has a body, so that it counts as flesh under clothes and armor.
func _can_live() -> bool:
	return false


## The ability of a kind, or null. Each kind has an `of` that returns its own
## type, so use that: AttackAbility.of(data).
func find_ability(kind: Script) -> Ability:
	return find_part(kind)


## The same as its data file has it, without the upgrades of a run. For CombatTables.
func find_part(kind: Script) -> Ability:
	for ability: Ability in abilities:
		if is_instance_of(ability, kind):
			return ability
	return null
