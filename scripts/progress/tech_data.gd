## TechData — resource describing one technology. What it unlocks names it: see needs_tech
## in EntityData. Research does the work, in buildings with a ResearchAbility.
class_name TechData
extends EntityData

enum Branch { FORTIFICATION, FLESH, SETTLEMENT }

@export var branch: Branch = Branch.FORTIFICATION

## All of these must be known first.
@export var requires: Array[TechData] = []

## Seconds one laboratory takes.
@export var research_time: float = 45.0

@export var bonuses: Array[StatBonus] = []


## The technologies that are still missing for it.
func missing() -> Array[TechData]:
	return requires.filter(func(tech: TechData) -> bool: return not Progress.knows(tech.id))
