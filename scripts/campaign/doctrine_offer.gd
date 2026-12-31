## DoctrineOffer — one of the things that the faction can pick after it has captured a world: a
## doctrine and the small modifiers that come with it. After an uprising there is only a modifier.
class_name DoctrineOffer
extends RefCounted

var doctrine: FactionAsset = null
var modifiers: Array[FactionAsset] = []


func save() -> Dictionary:
	return {
		"doctrine": doctrine.id if doctrine != null else "",
		"modifiers": modifiers.map(func(asset: FactionAsset) -> String: return asset.id),
	}


## Null if anything of it has left the game since.
static func restored(saved: Dictionary, recipe: CampaignRecipe) -> DoctrineOffer:
	var result := DoctrineOffer.new()
	result.doctrine = recipe.asset(saved["doctrine"])
	if result.doctrine == null and saved["doctrine"] != "":
		return null
	for id: String in saved["modifiers"]:
		if recipe.asset(id) == null:
			return null
		result.modifiers.append(recipe.asset(id))
	return result
