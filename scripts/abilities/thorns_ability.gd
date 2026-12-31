## ThornsAbility — hurts whoever hits it hand to hand. HordeManager does this for the player's
## units and buildings.
class_name ThornsAbility
extends Ability

const TYPES: PackedInt32Array = [ArmorAbility.Damage.PIERCE]

## Damage to the attacker for every hit.
@export var damage: float = 3.0
## Damage per second to whoever walks right beside it, for buildings. HardGround does this.
@export var near: float = 0.0
## What the spikes are imbued with. See Element.near.
@export var elements: Array[Element] = []


## The thorns of a type of unit, or null.
static func of(data: EntityData) -> ThornsAbility:
	return data.find_ability(ThornsAbility) as ThornsAbility


## Spikes from several doctrines are all there.
func joined(other: Ability) -> Ability:
	var result: ThornsAbility = duplicate()
	result.damage += other.damage
	result.near += other.near
	result.elements = elements.duplicate()
	for element: Element in other.elements:
		if element not in elements:
			result.elements.append(element)
	return result
