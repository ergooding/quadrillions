## Ability — base of the parts a type of building, unit, enemy or scattered thing is put
## together from.
## A type lists the abilities it has in its data file, at most one of each kind.
##
## An ability only holds settings. The systems in the scene do the work, for
## everything that has the ability: see each kind for which one. What changes
## during play, such as a cooldown, is kept there, because the settings are shared
## by everything of the type.
##
## To add a kind, extend this, give it an `of` like the others have, and let a
## system act on it.
class_name Ability
extends Resource


## What becomes of it if a doctrine gives a type the same kind of part again. See TypeChange.adds.
func joined(_other: Ability) -> Ability:
	return self
