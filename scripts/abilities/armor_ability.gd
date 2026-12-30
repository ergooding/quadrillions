## ArmorAbility — how well a body withstands each type of damage, and how firmly it holds its ground.
## AttackAbility.damage_to counts it in, for enemies, the player's units and buildings. Everything
## that fights has one: CombatTables makes it from the size, the job and the row of a type.
class_name ArmorAbility
extends Ability

enum Kind { LIGHT, MEDIUM, HEAVY, BUILDING }

## The physical types of damage. The first three are ballistic, the others melee.
enum Damage { GENERIC, PIERCING, EXPLOSIVE, SLASH, PIERCE, CRUSH }

const KIND_NAMES: Array[String] = ["Light", "Medium", "Heavy", "Building"]
const DAMAGE_NAMES: Array[String] = [
	"generic ballistic", "piercing ballistic", "explosive", "slash", "pierce", "crush"]

## Heavier bodies push lighter ones aside, and never the other way round.
@export var kind: Kind = Kind.LIGHT

## So many who stand together fill a spot like one unit of the next heavier kind, and nobody else
## stands there. 0 if that doesn't matter for it. For the player's units, see Crowding.
@export var shares: int = 0

## The share of each type of damage that it takes off, in the order of Damage. Less than 0 makes
## the damage larger.
@export var against: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

## Added to all of them, by upgrades.
@export var more: float = 0.0

## Added to all of them while a unit stands and closes the way.
@export var standing: float = 0.0

const MOST: float = 0.8


## The armor of a type of building, unit or enemy, or null.
static func of(data: EntityData) -> ArmorAbility:
	return data.find_ability(ArmorAbility) as ArmorAbility


## The kind of armor of a type. Without any, it is light.
static func kind_of(data: EntityData) -> Kind:
	var armor := of(data)
	return Kind.LIGHT if armor == null else armor.kind


## The share of a type of damage that it takes off. pierced is how much of its armor something
## goes through, from 0 to 1, which never makes a weak spot better.
func share_against(type: Damage, stands: bool = false, pierced: float = 0.0) -> float:
	var share := against[type] + more + (standing if stands else 0.0)
	return minf(share * (1.0 - pierced) if share > 0.0 else share, MOST)


## Such as "crush and slash", or "" for damage that no armor stops.
static func describe(types: PackedInt32Array) -> String:
	var names := PackedStringArray()
	for type: int in types:
		names.append(DAMAGE_NAMES[type])
	return " and ".join(names)


## What it is good and bad against, such as "50% less generic ballistic, 25% more slash damage".
func summary(stands: bool = false) -> String:
	var parts := PackedStringArray()
	for type: int in range(DAMAGE_NAMES.size()):
		var share := roundi(share_against(type, stands) * 100.0)
		if share != 0:
			parts.append("%d%% %s %s" % [absi(share), "less" if share > 0 else "more", DAMAGE_NAMES[type]])
	return "normal damage of every type" if parts.is_empty() else ", ".join(parts) + " damage"
