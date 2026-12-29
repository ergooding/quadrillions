## AbilityChange — one number of a part that becomes another with an upgrade, such as the damage
## of an attack. UnitUpgradeData lists these.
class_name AbilityChange
extends Resource

## What the numbers are called, as part and property. One whose name is missing here isn't
## told to the player, so the text of the upgrade has to.
const NAMES: Dictionary = {
	"MoveAbility.speed": "speed",
	"SightAbility.radius": "sight",
	"AttackAbility.damage": "damage",
	"AttackAbility.reach": "range",
	"AttackAbility.splash": "splash",
	"AttackAbility.interval": "attack speed",
	"AttackAbility.at_close:damage": "damage up close",
	"AttackAbility.against_buildings": "damage to buildings",
	"ArmorAbility.more": "armor against everything",
	"AttackAbility.salvo": "targets at once",
	"NoticeAbility.distance": "range of its call",
	"LeechAbility.share": "healing from kills",
	"BlockAbility.line_length": "cells closed",
	"ArmorAbility.standing": "armor while it stands",
	"MendAbility.amount": "healing",
	"MendAbility.radius": "healing range",
	"BurstAbility.damage": "burst damage",
	"BurstAbility.radius": "burst size",
}

## The class of the part, such as "AttackAbility". A type without it isn't changed.
@export var part: String = ""
## The number in it, or one in what it holds, such as "push:radius".
@export var property: String = ""

## It is multiplied by the first, and then the second is added.
@export var factor: float = 1.0
@export var plus: float = 0.0


func fits(ability: Ability) -> bool:
	return ability.get_script().get_global_name() == part


## Change a part. It must be a copy: data files stay as they are. What it holds is copied here.
func apply(ability: Ability) -> void:
	var holder: Resource = ability
	var steps := property.split(":")
	for i: int in range(steps.size() - 1):
		var held: Resource = holder.get(steps[i])
		if held == null:
			return
		held = held.duplicate()
		holder.set(steps[i], held)
		holder = held
	var value: Variant = holder.get(steps[-1])
	holder.set(steps[-1], value * factor + plus)


## Such as "+30% damage", or "" if it has no name.
func describe() -> String:
	var title: String = NAMES.get("%s.%s" % [part, property], "")
	if title == "":
		return ""
	if part == "ArmorAbility":
		return "%+d%% %s" % [roundi(plus * 100.0), title]
	if plus != 0.0:
		return "%s %s" % [("%+.1f" % plus).trim_suffix(".0"), title]
	# Less time between two attacks is more speed.
	return "%s %s" % [StatBonus.percent(1.0 / factor if property == "interval" else factor), title]
