## TypeChange — an AbilityChange that lasts for a whole run and says for whom: some types of
## building or unit by their id, or all towers or units. FactionAsset lists these. It changes a
## number of a part, or gives the type a part that it doesn't have.
##
## Progress puts them on top of the upgrades of a run, so whoever asks for a part gets the changed
## one, as with AbilityChange.
class_name TypeChange
extends AbilityChange

enum Who { NAMED, TOWERS, UNITS }

@export var who: Who = Who.NAMED
## The ids, for NAMED. All levels of a building have the same.
@export var types: PackedStringArray = []

## A part that they get, instead of changing a number. A type that has one already keeps its
## own, or both become one: see Ability.joined.
@export var adds: Ability = null
## What the property is from now on, for one that holds something, such as a Push. A property that
## is true or false is switched on by any plus above 0.
@export var becomes: Resource = null


func is_for(data: EntityData) -> bool:
	match who:
		Who.TOWERS:
			return data is BuildingData and (data as BuildingData).is_tower()
		Who.UNITS:
			return data is UnitData
	return data.id in types and (data is BuildingData or data is UnitData)


## The same several times over, for something that was picked more than once.
func times(count: int) -> TypeChange:
	if count == 1 or adds != null or becomes != null:
		return self
	var result: TypeChange = duplicate()
	result.factor = 1.0 + (factor - 1.0) * count
	result.plus = plus * count
	return result


## The parts of a type after some changes. The ones that change are copies.
static func improve(parts: Array[Ability], changes: Array[TypeChange]) -> Array[Ability]:
	var result: Array[Ability] = parts.duplicate()
	for change: TypeChange in changes:
		if change.adds == null:
			continue
		var has_one := false
		for i: int in range(result.size()):
			if result[i].get_script() == change.adds.get_script():
				result[i] = result[i].joined(change.adds)
				has_one = true
		if not has_one:
			result.append(change.adds)
	for i: int in range(result.size()):
		var wanted := changes.filter(func(change: TypeChange) -> bool:
			return change.adds == null and change.fits(result[i]))
		if wanted.is_empty():
			continue
		result[i] = result[i].duplicate()
		for change: TypeChange in wanted:
			change.apply(result[i])
	return result


func apply(ability: Ability) -> void:
	var steps := property.split(":")
	var held: Variant = ability.get(steps[0])
	if held is Dictionary:   # such as "per_minute:money", if it has any
		if held.has(steps[1]):
			held = held.duplicate()
			held[steps[1]] = held[steps[1]] * factor + plus
			ability.set(steps[0], held)
		return
	if steps[0] == "on_hit" and held == null:
		ability.set(steps[0], HitEffect.new())   # so far its hits did nothing else
	if becomes != null:
		ability.set(property, becomes)
	elif held is bool:
		ability.set(property, held or plus > 0.0)
	elif held is int:
		ability.set(property, roundi(held * factor + plus))
	else:
		super(ability)
