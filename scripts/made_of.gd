## MadeOf — how much of every model shows which material, as a share of its surface. The file
## resources/materials/made_of.tres is written by art/made_of.py after every export of models, so
## that nobody has to say what a thing is made of. EntityData.made_of asks here.
class_name MadeOf
extends Resource

const FOLDER: String = "res://resources/materials/"

## Name of a model -> {id of a Substance: share from 0 to 1}, the largest first.
@export var shares: Dictionary = {}

static var _known: MadeOf = null


## What a model counts as, or null if it has none of these materials. Whoever can be alive counts
## as flesh as soon as enough of it shows between clothes and armor. What can't be alive never does,
## however much flesh has grown over it.
static func of(model: PackedScene, can_live: bool) -> Substance:
	if model == null:
		return null
	if _known == null:
		_known = load(FOLDER + "made_of.tres")
	var found: Dictionary = _known.shares.get(model.resource_path.get_file().get_basename(), {})
	var main: Substance = null
	for id: String in found:
		var substance: Substance = load(FOLDER + id + ".tres")
		if substance.living_from > 0.0:
			if can_live and found[id] >= substance.living_from:
				return substance
		elif main == null:
			main = substance
	return main
