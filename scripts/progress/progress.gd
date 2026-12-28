## Progress — autoload singleton.
## What the player has unlocked in this run, and the bonuses that apply. Research and
## Government change it; everything that builds, trains or fights asks it.
extends Node

## Emitted when a technology is known or a bonus has changed.
signal changed

var _known: Dictionary = {}     # id of a technology -> TechData
var _bonuses: Dictionary = {}   # whoever gives them, such as a TechData -> Array of StatBonus
var _factors: Dictionary = {}   # StatBonus.Stat -> all of its factors multiplied


## Forget the current run. Called before the scene is changed.
func reset() -> void:
	_known.clear()
	_bonuses.clear()
	_factors.clear()
	changed.emit()


# ---------------------------------------------------------------------------
# Technologies
# ---------------------------------------------------------------------------

func learn(tech: TechData) -> void:
	if knows(tech.id):
		return
	_known[tech.id] = tech
	set_bonuses(tech, tech.bonuses)


func knows(id: String) -> bool:
	return _known.has(id)


func known_count() -> int:
	return _known.size()


## Why something can't be built, trained or upgraded to yet, or "".
func problem(data: EntityData) -> String:
	return tech_problem(data.needs_tech)


## The same for what needs a technology, which may be null.
func tech_problem(tech: TechData) -> String:
	if tech == null or knows(tech.id):
		return ""
	return "Research %s at a Laboratory first." % tech.display_name


# ---------------------------------------------------------------------------
# Bonuses
# ---------------------------------------------------------------------------

## The bonuses from one source, in place of what it gave before. None takes them away.
func set_bonuses(source: Variant, bonuses: Array[StatBonus]) -> void:
	if bonuses.is_empty():
		_bonuses.erase(source)
	else:
		_bonuses[source] = bonuses
	_factors.clear()
	for given: Array in _bonuses.values():
		for bonus: StatBonus in given:
			_factors[bonus.stat] = _factors.get(bonus.stat, 1.0) * bonus.factor
	changed.emit()


## What to multiply a number with.
func factor(stat: StatBonus.Stat) -> float:
	return _factors.get(stat, 1.0)
