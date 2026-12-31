## Writes down what every unit, building, local and crowd is, for the unit editor: its numbers as the
## game has them, its parts and which sounds it makes. editor/build.py runs it:
##   godot --headless --path . res://editor/dump.tscn -- <file.json>
extends Node

const GROUPS: Array = [
	["Your units", "unit_data"], ["Your buildings", "building_data"],
	["Locals", "enemy_data"], ["Their buildings", "native_buildings"]]
## Said elsewhere in what is written, or of no use to the player's balance.
const LEFT_OUT: Array[String] = [
	"id", "display_name", "description", "story", "icon", "model", "sound", "abilities", "hotkey", "script",
	"resource_name", "resource_path", "resource_local_to_scene", "upgrades", "improvements", "look",
	"color", "shot_color", "route_color", "material"]

var _recipe: SoundRecipe = load("res://resources/sound_data/standard.tres")

var _blank: Dictionary = {}   # Script -> one with nothing set


func _ready() -> void:
	CombatTables.apply()
	var peoples: Dictionary = {}
	var all: Array = []
	for file: String in _files("civilizations"):
		var people := load("res://resources/civilizations/" + file) as Civilization
		if people == null:
			continue
		for data: EntityData in people.people + people.buildings:
			peoples[data.id] = people
	for group: Array in GROUPS:
		for file: String in _files(group[1]):
			var path := "res://resources/%s/%s" % [group[1], file]
			var data := load(path) as EntityData
			if data != null:
				all.append(_entity(data, group[0], path, peoples.get(data.id)))
	for file: String in _files("civilizations"):
		var people := load("res://resources/civilizations/" + file) as Civilization
		if people != null:
			all.append(_crowd(people))
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string(JSON.stringify(all))
	out.close()
	print("dumped ", all.size())
	get_tree().quit()


func _files(folder: String) -> PackedStringArray:
	var names := DirAccess.get_files_at("res://resources/" + folder)
	var found := PackedStringArray()
	for name: String in names:
		if name.ends_with(".tres"):
			found.append(name)
	return found


func _entity(data: EntityData, group: String, path: String, people: Civilization) -> Dictionary:
	var parts: Array = [{"name": "", "script": (data.get_script() as Script).resource_path, "values": _values(data)}]
	for ability: Ability in data.abilities:
		if ability != null:
			var script := ability.get_script() as Script
			parts.append({
				"name": String(script.get_global_name()).trim_suffix("Ability").capitalize(),
				"script": script.resource_path, "values": _values(ability)})
	var result := {
		"id": path.get_file().get_basename(), "name": data.display_name, "group": group, "file": path.trim_prefix("res://"),
		"people": people.display_name if people != null else "", "about": data.description, "story": data.story,
		"parts": parts, "sounds": _sounds(data), "worth": data.worth,
		"color": data.color.to_html(false), "size": data.size, "height": data.height, "stride": data.stride,
		"made_of": data.made_of().display_name if data.made_of() != null else "",
		"model": data.model.resource_path.get_file().get_basename() if data.model != null else ""}
	var attack := AttackAbility.of(data)
	if attack != null and attack.interval > 0.0:
		var members: int = data.get("members") if data is UnitData else 1
		result["per_second"] = attack.damage * attack.salvo * members / attack.mean_interval()
		result["interval"] = attack.interval
	if data is UnitData:
		result["retired"] = data.is_retired
		result["changes"] = data.upgrades.map(func(u: UnitUpgradeData) -> Dictionary:
			return {"id": u.resource_path.get_file().get_basename(), "name": u.display_name, "about": u.description, "graft": u.graft})
	elif data is BuildingData:
		result["footprint"] = [data.footprint.x, data.footprint.y]
		result["changes"] = data.improvements.map(func(i: ImprovementData) -> Dictionary:
			return {"id": i.id, "name": i.display_name, "about": i.description, "levels": i.steps.size()})
	return result


## What a data file sets, by name. A part in a part goes in with its name in front.
func _values(from: Resource, before: String = "") -> Dictionary:
	var script := from.get_script() as Script
	var result: Dictionary = {}
	for property: Dictionary in from.get_property_list():
		if not (property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and property["usage"] & PROPERTY_USAGE_STORAGE):
			continue
		var name: String = property["name"]
		if LEFT_OUT.has(name):
			continue
		var value: Variant = from.get(name)
		if name != "max_health" and name != "members" and value == _usual(script, name) and not (value is float and name in ["damage", "interval", "reach", "speed"]):
			continue
		if value is Resource:
			var named: Variant = value.get("display_name")
			if (named == null or named == "") and not value.resource_path.contains("::") and value.resource_path != "":
				named = value.resource_path.get_file().get_basename().capitalize()
			if named != null and named != "":
				result[before + name] = named
			else:
				result.merge(_values(value, before + name + ": "))
		elif value is Array and not value.is_empty() and value[0] is Resource:
			result[before + name] = value.map(func(one: Resource) -> String:
				var named: Variant = one.get("display_name")
				return named if named != null and named != "" else one.resource_path.get_file().get_basename().capitalize())
		elif value is Vector2i:
			result[before + name] = "%d × %d" % [value.x, value.y]
		elif name.ends_with("types"):
			result[before + name] = Array(value).map(func(one: int) -> String: return CombatTables.DAMAGE_TYPES[one])
		elif value is PackedFloat32Array or value is PackedInt32Array or value is PackedStringArray:
			result[before + name] = Array(value)
		elif value is bool or value is int or value is float or value is String or value is Dictionary or value is Array:
			result[before + name] = value
	return result


## What it is if a data file doesn't say.
func _usual(script: Script, name: String) -> Variant:
	if not _blank.has(script):
		_blank[script] = script.new()
	return _blank[script].get(name)


func _sounds(data: EntityData) -> Array:
	var found: Array = []
	var add := func(role: String, kind: Resource, own: bool = true) -> void:
		if kind != null:
			found.append({"role": role, "id": kind.resource_path.get_file().get_basename(), "own": own})
	var set := data.sound
	var attack := AttackAbility.of(data)
	if attack != null and attack.is_ranged():
		if attack.look != null and attack.look.build_up != null:
			add.call("Builds up", attack.look.build_up)
		add.call("Shoots", attack.look.sound if attack.look != null and attack.look.sound != null else _recipe.shot)
		if attack.splash > 0.0 and attack.is_lobbed:
			add.call("Lands", _recipe.landing, false)
	if set != null:
		if attack != null and (not attack.is_ranged() or attack.at_close != null):
			add.call("Strikes", set.strike)
		add.call("Steps", set.step)
		add.call("Steps, several of them", set.step_in_group)
	var burst := BurstAbility.of(data)
	if burst != null:
		add.call("Bursts", _recipe.explosion if data is BuildingData else _recipe.burst, false)
	if data is BuildingData:
		if set != null and set.own != null:
			add.call("While selected", set.own)
		elif MoveAbility.of(data) == null:
			add.call("While selected", _recipe.building, false)
		add.call("Is hit", data.made_of().blow, false)
		add.call("Falls", _recipe.collapse, false)
	elif data is UnitData:
		add.call("Is hit", data.made_of().blow, false)
		add.call("Dies", set.death if set != null and set.death != null else _recipe.large_death, set != null and set.death != null)
	else:
		if data.made_of() != null:
			add.call("Is shot", data.made_of().hit, false)
		var usual: SoundKind = _recipe.large_death if data.weight >= _recipe.large_from else _recipe.small_death
		add.call("Dies", set.death if set != null and set.death != null else usual, set != null and set.death != null)
	return found


func _crowd(people: Civilization) -> Dictionary:
	var parts: Array = []
	var sounds: Array = []
	for i: int in range(people.march.size() + _recipe.crowd_layers.size()):
		var is_own := i < people.march.size()
		var layer: CrowdLayer = people.march[i] if is_own else _recipe.crowd_layers[i - people.march.size()]
		var values := _values(layer)
		values.erase("sound")
		var role: String = (["A few on their way", "A column"][i] if is_own else ["Dozens", "Hundreds"][i - people.march.size()])
		parts.append({"name": role, "script": "res://scripts/sound/crowd_layer.gd", "values": values})
		sounds.append({"role": role, "id": layer.sound.resource_path.get_file().get_basename(), "own": is_own})
	return {
		"id": "crowd_" + people.id, "name": people.display_name + " crowd", "group": "Crowds", "people": people.display_name,
		"file": people.resource_path.trim_prefix("res://"), "about": people.description, "story": "", "parts": parts,
		"sounds": sounds, "worth": 0.0, "model": "", "made_of": "", "color": people.color.to_html(false),
		"crowd": people.people.map(func(d: EntityData) -> String: return d.resource_path.get_file().get_basename())}
