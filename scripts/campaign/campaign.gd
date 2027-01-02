## Campaign — the sector and the faction between runs: which worlds are held, what is in
## orbit, and which doctrines and infrastructure help the next expedition. It is saved after
## every change. SectorScreen shows it, and GameRun starts expeditions from it.
##
## One expedition, won or lost, takes a cycle. A new world has to be explored. After an
## expedition the natives of a held world may rise up: the next expedition can defend it, and
## otherwise the world is lost.
class_name Campaign
extends RefCounted

enum Outcome { NONE, WON, LOST }

const PATH: String = "user://campaign.json"
const RECIPE: String = "res://resources/campaign_data/standard.tres"
const VERSION: int = 1

const NAME_STARTS: Array[String] = [
	"Vor", "Kel", "Ash", "Mir", "Tal", "Oru", "Sen", "Dra", "Hal", "Ith", "Bel", "Cor", "Nym", "Ul", "Pra",
]
const NAME_ENDS: Array[String] = [
	"ane", "is", "oth", "ara", "une", "ek", "imar", "os", "ella", "id", "ond", "ys", "enta", "ur", "axa",
]

## The campaign being played, or null in a skirmish or in the menu.
static var current: Campaign = null

var recipe: CampaignRecipe = null
var campaign_seed: int = 0
## True if the first world is a tutorial. See lesson.
var has_tutorial: bool = false
## How many locals there are everywhere. It stays the same for the whole campaign.
var difficulty: Difficulty = null
var cycle: int = 1
var charters: int = 0
var stock: Dictionary = {}
var worlds: Array[World] = []
## The doctrines that were picked, each once.
var doctrines: Array[FactionAsset] = []
## The small modifiers that came with them. One that came twice is in here twice. What they do now
## is in held_modifiers.
var modifiers: Array[FactionAsset] = []
## What to pick one from, or none.
var offers: Array[DoctrineOffer] = []
## Picks that are still to come after this one, as the number of modifiers of each. A campaign from
## before doctrines were rules gets one for every doctrine it had.
var owed: Array[int] = []
## The technologies that every expedition knows from the start, in the order they were kept.
var kept: Array[TechData] = []
## What the last expedition has researched and the faction hasn't kept yet. Empty unless there is
## one to keep. See can_keep.
var researched: Array[TechData] = []
var outcome: Outcome = Outcome.NONE
## The world an expedition is on, or -1, and what it took along.
var expedition: int = -1
var expedition_cargo: Dictionary = {}
## What happened in the sector since the last expedition was sent, in sentences.
var news: Array[String] = []

## Tests use another file, so that they leave the player's campaign alone.
var path: String = PATH


# ---------------------------------------------------------------------------
# Making, saving and loading
# ---------------------------------------------------------------------------

## Without a difficulty it is the one that is picked at first.
static func create(
		new_seed: int, with_tutorial: bool = false, p_difficulty: Difficulty = null) -> Campaign:
	var result := Campaign.new()
	result.recipe = load(RECIPE) as CampaignRecipe
	result.campaign_seed = new_seed
	result.difficulty = p_difficulty if p_difficulty != null else result.recipe.default_difficulty
	result.has_tutorial = with_tutorial
	result.charters = result.recipe.charters
	result.stock = result.recipe.starting_stock.duplicate()
	result._make_sector()
	return result


## Make a new campaign the current one. It takes the place of the saved one for good, so ask
## the player first if that one has_progress.
static func begin_new(with_tutorial: bool = false, p_difficulty: Difficulty = null) -> void:
	current = create(randi_range(1, 999999), with_tutorial, p_difficulty)
	current.save()


static func has_saved(at: String = PATH) -> bool:
	return FileAccess.file_exists(at)


## The saved campaign, or null if there is none that can be read.
static func load_saved(at: String = PATH) -> Campaign:
	if not has_saved(at):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(at))
	if not data is Dictionary or data.get("version") != VERSION:
		push_warning("Campaign: the saved campaign can't be read")
		return null
	return from_data(data, at)


## A campaign as to_data described it, to be saved at a path from now on.
static func from_data(data: Dictionary, at: String = PATH) -> Campaign:
	# The seed gives the sector, and the file only what has happened since.
	var result := create(int(data["seed"]), data.get("has_tutorial", false))
	result.path = at
	result.difficulty = result.recipe.difficulty(data.get("difficulty", ""))
	result.cycle = int(data["cycle"])
	result.charters = int(data["charters"])
	result.stock = _whole(data["stock"])
	result.outcome = int(data["outcome"]) as Outcome
	result.expedition = int(data["expedition"])
	result.expedition_cargo = _whole(data["expedition_cargo"])
	result.doctrines = result._assets(data["doctrines"])
	for i: int in range(mini(result.worlds.size(), data["held"].size())):
		if data["held"][i]:
			result.worlds[i].capture()
		result.worlds[i].asset = result.recipe.asset(data["built"][i])
	# These came later, so older saves don't have them.
	var rising: Array = data.get("uprisings", [])
	for i: int in range(mini(result.worlds.size(), rising.size())):
		if result.worlds[i].is_held():
			result.worlds[i].uprising = result.recipe.uprising(rising[i])
	var captured: Array = data.get("captured", [])
	for i: int in range(mini(result.worlds.size(), captured.size())):
		result.worlds[i].was_captured = captured[i]
	result.modifiers = result._assets(data.get("modifiers", []))
	result._bring_back_offers(data)
	result.kept = _techs_at(data.get("kept", []))
	result.researched = _techs_at(data.get("researched", []))
	result.news.assign(data.get("news", []))
	return result


func save() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Campaign: can't write to %s" % path)
		return
	file.store_string(JSON.stringify(to_data(), "\t"))


## All that has happened in it, in plain values.
func to_data() -> Dictionary:
	return {
		"version": VERSION,
		"seed": campaign_seed,
		"has_tutorial": has_tutorial,
		"difficulty": difficulty.id,
		"cycle": cycle,
		"charters": charters,
		"stock": stock,
		"outcome": outcome,
		"expedition": expedition,
		"expedition_cargo": expedition_cargo,
		"doctrines": doctrines.map(func(asset: FactionAsset) -> String: return asset.id),
		"modifiers": modifiers.map(func(asset: FactionAsset) -> String: return asset.id),
		"offers": offers.map(func(offer: DoctrineOffer) -> Dictionary: return offer.save()),
		"owed": owed,
		"held": worlds.map(func(world: World) -> bool: return world.is_held()),
		"built": worlds.map(func(world: World) -> String:
			return world.asset.id if world.asset != null else ""),
		"uprisings": worlds.map(func(world: World) -> String:
			return world.uprising.id if world.is_rising() else ""),
		"captured": worlds.map(func(world: World) -> bool: return world.was_captured),
		"kept": SaveLinks.paths_of(kept),
		"researched": SaveLinks.paths_of(researched),
		"news": news,
	}


## True if another one is at the same point: the same expedition of the same campaign.
func is_same_moment(other: Campaign) -> bool:
	return other != null and (
		campaign_seed == other.campaign_seed and cycle == other.cycle
		and expedition == other.expedition)


func _assets(ids: Array) -> Array[FactionAsset]:
	var result: Array[FactionAsset] = []
	for id: String in ids:
		if recipe.asset(id) != null:
			result.append(recipe.asset(id))
	return result


## Those that were there to pick from. Older campaigns had doctrines that are gone: each of them,
## and one that was still to be picked, is worth a new pick.
func _bring_back_offers(data: Dictionary) -> void:
	if outcome != Outcome.NONE:
		return
	if data.has("offers"):
		owed.assign(data.get("owed", []).map(func(count: float) -> int: return int(count)))
		for saved: Dictionary in data["offers"]:
			var offer := DoctrineOffer.restored(saved, recipe)
			if offer != null:
				offers.append(offer)
		if offers.is_empty() and not data["offers"].is_empty():
			owed.push_front(_modifiers_in(0))
	else:
		var lost: int = data["doctrines"].size() - doctrines.size() + mini(data["offer"].size(), 1)
		var rings: Array = worlds.filter(func(world: World) -> bool: return world.is_held()).map(
			func(world: World) -> int: return world.ring)
		for i: int in range(lost):
			owed.append(_modifiers_in(rings[i] if i < rings.size() else 0))
	if offers.is_empty():
		_offer_next()


static func _techs_at(paths: Array) -> Array[TechData]:
	var result: Array[TechData] = []
	for path: String in paths:
		var tech := SaveLinks.data_at(path) as TechData
		if tech != null:   # it may have left the game since
			result.append(tech)
	return result


## JSON makes every number a fraction.
static func _whole(amounts: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for type: String in amounts:
		result[type] = int(amounts[type])
	return result


func _make_sector() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([campaign_seed, "sector"])
	var names: Dictionary = {}
	for ring: int in range(recipe.rings):
		# Different types beside each other, so that there is something to choose.
		var types: Array[WorldType] = []
		for place: int in range(recipe.worlds_per_ring):
			if types.is_empty():
				types = recipe.world_types.duplicate()
			var type: WorldType = types.pop_at(rng.randi_range(0, types.size() - 1))
			var world := _add_world(type, ring, place, rng)
			while world.name == "" or names.has(world.name):
				world.name = (
					NAME_STARTS[rng.randi_range(0, NAME_STARTS.size() - 1)]
					+ NAME_ENDS[rng.randi_range(0, NAME_ENDS.size() - 1)]
				)
			names[world.name] = true
	var last := _add_world(recipe.last_world, recipe.rings, 0, rng)
	last.name = recipe.last_world.display_name
	_settle_natives()
	if has_tutorial:
		# After everything that rolls dice, so that the rest of the sector is as without it.
		lesson().type = recipe.tutorial_world
		lesson().mission = recipe.tutorial_world.missions[0]
	for world: World in worlds:
		if world.ring == recipe.rings:
			continue
		if world.ring == recipe.rings - 1:
			world.links = [worlds.size() - 1]
			continue
		var next := (world.ring + 1) * recipe.worlds_per_ring
		world.links = [next + world.place]
		var other := (world.place + (1 if rng.randf() < 0.5 else -1))
		if other >= 0 and other < recipe.worlds_per_ring:
			world.links.append(next + other)


func _add_world(type: WorldType, ring: int, place: int, rng: RandomNumberGenerator) -> World:
	var world := World.new()
	world.type = type
	world.ring = ring
	world.place = place
	world.run_seed = rng.randi_range(1, 999999)
	world.mission = type.missions[rng.randi_range(0, type.missions.size() - 1)]
	worlds.append(world)
	return world


## Decide who lives where. This has dice of its own, so that the rest of a sector stays the
## same for its seed.
func _settle_natives() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([campaign_seed, "natives"])
	var left: Array[Civilization] = []
	for world: World in worlds:
		if world.ring == 0:
			world.civilization = recipe.first_civilization
		elif world.ring == recipe.rings:
			world.civilization = recipe.last_civilization
		else:
			if left.is_empty() or world.place == 0:
				left = recipe.civilizations.duplicate()
			world.civilization = left.pop_at(rng.randi_range(0, left.size() - 1))


# ---------------------------------------------------------------------------
# The tutorial
# ---------------------------------------------------------------------------

## The world of the tutorial, in the middle of the outer ring, or null. The others can only be
## reached once it was captured.
func lesson() -> World:
	return worlds[recipe.worlds_per_ring / 2] if has_tutorial else null


## True for that world as long as the player hasn't captured it. After that it is like others.
func is_lesson(world: World) -> bool:
	return has_tutorial and world == lesson() and not world.was_captured


## True right after the player has captured it, until they have picked a doctrine.
func has_just_learned() -> bool:
	return has_tutorial and lesson().was_captured and doctrines.is_empty()


# ---------------------------------------------------------------------------
# How far it is
# ---------------------------------------------------------------------------

## True if there is something to lose: an expedition was sent, and the campaign isn't over.
func has_progress() -> bool:
	return outcome == Outcome.NONE and (cycle > 1 or expedition >= 0)


## How far it is, in a sentence.
func summary() -> String:
	var held := worlds.filter(func(world: World) -> bool: return world.is_held()).size()
	var text := "Your campaign on %s is in cycle %d, with %d %s held and %d %s left" % [
		difficulty.display_name, cycle, held, "world" if held == 1 else "worlds",
		charters, "charter" if charters == 1 else "charters",
	]
	if expedition >= 0:
		text += ", and an expedition on %s" % worlds[expedition].name
	return text + "."


# ---------------------------------------------------------------------------
# What the faction has
# ---------------------------------------------------------------------------

## Each small modifier once, as strong as its picks have made it.
func held_modifiers() -> Array[FactionAsset]:
	var result: Array[FactionAsset] = []
	for i: int in range(modifiers.size()):
		if modifiers.find(modifiers[i]) == i:
			result.append(modifiers[i].at_pick(modifiers.count(modifiers[i])))
	return result


## What a modifier would be after getting it now.
func after_pick(modifier: FactionAsset) -> FactionAsset:
	return modifier.at_pick(modifiers.count(modifier) + 1)


## The doctrines and modifiers, and the infrastructure of every held world.
func assets() -> Array[FactionAsset]:
	var result: Array[FactionAsset] = doctrines.duplicate()
	result.append_array(held_modifiers())
	for world: World in worlds:
		if world.is_held() and world.asset != null:
			result.append(world.asset)
	return result


## How many settlements the natives have on a world. It stays the same for a world.
func settlements_of(world: World) -> int:
	if world.type.settlements > 0:
		return world.type.settlements
	var amount := recipe.settlements[mini(world.ring, recipe.settlements.size() - 1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world.run_seed, "settlements"])
	return rng.randi_range(amount.x, amount.y)


## How strong the natives of a world are now, all together. 1 is like a skirmish.
func danger_of(world: World) -> float:
	var danger := (
		recipe.first_danger + recipe.danger_per_ring * world.ring
		+ recipe.danger_per_cycle * (cycle - 1)
	)
	danger *= world.type.danger_factor * difficulty.locals
	for asset: FactionAsset in assets():
		danger *= asset.danger_factor
	return danger


## How much of what its mission wants in orbit a world asks for. 1 is all of it.
func shipping_of(world: World) -> float:
	return recipe.shipping_by_ring[mini(world.ring, recipe.shipping_by_ring.size() - 1)]


func cargo_limit() -> int:
	var limit := recipe.cargo_limit
	for asset: FactionAsset in assets():
		limit += asset.cargo
	return maxi(limit, 0)


## What a world brings in every cycle while it is held.
func yields_of(world: World) -> Dictionary:
	var factor := world.asset.yield_factor if world.asset != null else 1.0
	var result: Dictionary = {}
	for type: String in world.type.yields:
		result[type] = roundi(world.type.yields[type] * factor)
	return result


## What all held worlds bring in every cycle.
func income() -> Dictionary:
	var result: Dictionary = {}
	for world: World in worlds:
		if world.is_held():
			result = Economy.sum(result, yields_of(world))
	return result


## The held world whose natives have risen up, or null.
func rising_world() -> World:
	for world: World in worlds:
		if world.is_rising():
			return world
	return null


# ---------------------------------------------------------------------------
# What the player does
# ---------------------------------------------------------------------------

## True if a world can be reached: the outermost ones, and those linked to a held world.
func is_in_reach(world: World) -> bool:
	if world.ring == 0:
		return not has_tutorial or lesson().was_captured or world == lesson()
	var number := worlds.find(world)
	return worlds.any(func(other: World) -> bool: return other.is_held() and number in other.links)


## Why an expedition can't go to a world, or "".
func problem(world: World) -> String:
	if outcome != Outcome.NONE:
		return "This campaign is over."
	if not offers.is_empty():
		return "Pick %s first." % ("a doctrine" if offers[0].doctrine != null else "a modifier")
	if not researched.is_empty():
		return "Keep a technology first."
	if expedition >= 0 and worlds[expedition] != world:
		return "An expedition is still on %s." % worlds[expedition].name
	if world.is_held():
		return "" if world.is_rising() else "The faction holds this world."
	if not is_in_reach(world):
		if world.ring == 0:
			return "Capture %s first." % lesson().name
		return "Capture a world that leads here first."
	return ""


## Send an expedition, which takes its cargo out of the stockpile. One that was broken off
## starts again as it was sent.
func launch(world: World, cargo: Dictionary) -> RunSetup:
	if expedition < 0:
		expedition = worlds.find(world)
		expedition_cargo = {}
		for type: String in cargo:
			var amount := mini(mini(cargo[type], stock.get(type, 0)), cargo_limit())
			if amount > 0:
				expedition_cargo[type] = amount
				stock[type] -= amount
		news.clear()
		save()
	var setup := RunSetup.new()
	setup.title = world.name
	setup.world_type = world.type
	setup.civilization = world.civilization
	setup.mission = world.next_mission()
	setup.is_defense = world.is_rising()
	setup.is_lesson = is_lesson(world)
	setup.run_seed = world.run_seed
	setup.danger = danger_of(world)
	setup.guards = difficulty.locals
	setup.shipping = shipping_of(world)
	setup.settlements = settlements_of(world)
	setup.cargo = expedition_cargo.duplicate()
	setup.stockpile = stock.duplicate()
	setup.assets = assets()
	setup.kept = kept.duplicate()
	setup.is_expedition = true
	return setup


## The expedition is over. What is in orbit by then stays, also if the world is lost. After a
## won one, the faction can keep one of the technologies that it knew.
func finish(is_won: bool, stockpile: Dictionary, known: Array[TechData] = []) -> void:
	var world := worlds[expedition]
	var was_defense := world.is_rising()
	var reward := world.next_mission().reward
	news.clear()
	# An uprising that nobody put down takes the world.
	var rising := rising_world()
	if rising != null and not (rising == world and is_won):
		news.append(_loss_of(rising))
		rising.lose()
	stock = Economy.sum(income(), stockpile)
	expedition = -1
	expedition_cargo = {}
	cycle += 1
	if is_won:
		var is_new := not world.was_captured
		world.capture()
		stock = Economy.sum(stock, reward)
		if was_defense:
			news.append("The uprising on %s is over, and the world is still yours." % world.name)
		if world.type == recipe.last_world:
			outcome = Outcome.WON
		else:
			if is_new:
				_offer_doctrines(_modifiers_in(world.ring))
			elif was_defense:
				_offer_modifiers()
			_offer_techs(known)
	elif is_lesson(world):
		news.append("%s is lost. A first lesson costs no charter, so try again." % world.name)
	elif not was_defense:
		charters -= 1
		if charters <= 0:
			outcome = Outcome.LOST
	if outcome == Outcome.NONE:
		_stir_natives(world)
	save()


static func _loss_of(world: World) -> String:
	return "%s has fallen to its locals%s." % [
		world.name, ", with its %s" % world.asset.display_name if world.asset != null else ""
	]


## The natives of a held world may rise up, but not where the last expedition was.
func _stir_natives(except: World) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([campaign_seed, "uprising", cycle])
	for world: World in worlds:
		if not world.is_held() or world == except or rng.randf() >= recipe.uprising_chance:
			continue
		world.uprising = recipe.uprisings[rng.randi_range(0, recipe.uprisings.size() - 1)]
		news.append("The locals of %s have risen up." % world.name)
		return


func pick(offer: DoctrineOffer) -> void:
	if offer in offers:
		if offer.doctrine != null:
			doctrines.append(offer.doctrine)
		modifiers.append_array(offer.modifiers)
		offers.clear()
		_offer_next()
		save()


## What still has to be kept before a technology can be, or none.
func missing_for(tech: TechData) -> Array[TechData]:
	return tech.requires.filter(func(needed: TechData) -> bool: return needed not in kept)


func can_keep(tech: TechData) -> bool:
	return tech in researched and missing_for(tech).is_empty()


## Know a technology from the start on every world from now on.
func keep(tech: TechData) -> void:
	if can_keep(tech):
		kept.append(tech)
		researched.clear()
		save()


## Upgrades of units aren't among them.
func _offer_techs(known: Array[TechData]) -> void:
	researched = known.filter(func(tech: TechData) -> bool:
		return tech is not UnitUpgradeData and tech not in kept)
	if not researched.any(can_keep):
		researched.clear()


## Build infrastructure on a held world, which can have one. Returns why that is not
## possible, or "".
func build(world: World, asset: FactionAsset) -> String:
	if not world.is_held():
		return "Capture this world first."
	if world.is_rising():
		return "Put down the uprising first."
	if world.asset != null:
		return "%s already has a %s." % [world.name, world.asset.display_name]
	for type: String in asset.cost:
		if stock.get(type, 0) < asset.cost[type]:
			return "Not enough %s in orbit." % Economy.display_name(type).to_lower()
	for type: String in asset.cost:
		stock[type] -= asset.cost[type]
	world.asset = asset
	save()
	return ""


## How many modifiers a doctrine brings along that is picked for a world in a ring.
func _modifiers_in(ring: int) -> int:
	return recipe.modifiers_by_ring[mini(ring, recipe.modifiers_by_ring.size() - 1)]


## The next of the picks that are still owed.
func _offer_next() -> void:
	if not owed.is_empty():
		_offer_doctrines(owed.pop_front())


## Any doctrines that the faction doesn't have, each with so many modifiers. Those that were turned
## down can come back.
func _offer_doctrines(modifier_count: int) -> void:
	var rng := _dice_of("doctrines")
	var left := recipe.doctrines.filter(
		func(doctrine: FactionAsset) -> bool: return doctrine not in doctrines)
	var small := _modifiers_left()
	offers.clear()
	while offers.size() < recipe.doctrines_offered and not left.is_empty():
		var offer := DoctrineOffer.new()
		offer.doctrine = left.pop_at(rng.randi_range(0, left.size() - 1))
		_add_modifiers(offer, modifier_count, small, rng)
		offers.append(offer)


## After an uprising there is one modifier to pick, out of several.
func _offer_modifiers() -> void:
	var rng := _dice_of("modifiers")
	var small := _modifiers_left()
	offers.clear()
	while offers.size() < recipe.doctrines_offered and not small.is_empty():
		var offer := DoctrineOffer.new()
		_add_modifiers(offer, 1, small, rng)
		offers.append(offer)


## Those that the faction can still get.
func _modifiers_left() -> Array:
	return recipe.modifiers.filter(
		func(modifier: FactionAsset) -> bool: return modifiers.count(modifier) < modifier.most_picks)


static func _add_modifiers(
		offer: DoctrineOffer, count: int, left: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(mini(count, left.size())):
		offer.modifiers.append(left.pop_at(rng.randi_range(0, left.size() - 1)))


## The number of picks is in it, because several can come in one cycle.
func _dice_of(what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([campaign_seed, what, cycle, doctrines.size(), modifiers.size()])
	return rng
