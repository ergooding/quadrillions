## TechData — resource describing one technology. What it unlocks names it: see needs_tech
## in EntityData. Research does the work, in buildings with a ResearchAbility.
class_name TechData
extends EntityData

enum Branch { BALLISTICS, FLESH, SETTLEMENT, MASONRY, ELEMENTS }

@export var branch: Branch = Branch.BALLISTICS

## All of these must be known first.
@export var requires: Array[TechData] = []

## Seconds one building takes.
@export var research_time: float = 45.0

@export var bonuses: Array[StatBonus] = []

## What the quartermaster may add when it is known: one of these, by chance. In the voice of
## "Comms lines" in scripts/help/CLAUDE.md, and about this very technology.
@export var remarks: PackedStringArray = []


## What the quartermaster says when it is known.
func announcement() -> PackedStringArray:
	var result := PackedStringArray(["%s is known." % display_name])
	if not remarks.is_empty():
		result.append(remarks[randi() % remarks.size()])
	return result


## The technologies that are still missing for it. While Progress.is_open, that is only the step
## before an upgrade of a unit, which builds on it.
func missing() -> Array[TechData]:
	return requires.filter(func(tech: TechData) -> bool:
		return not Progress.knows(tech.id) and (not Progress.is_open or tech is UnitUpgradeData))
