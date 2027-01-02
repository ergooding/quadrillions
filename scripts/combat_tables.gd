## CombatTables — puts the numbers of the tables in res://resources/combat/ into the data files of
## units, buildings and natives, at the start of every run and before the Handbook is written. The
## README there says what each column means. A number that has a column is only in the table,
## never in the .tres, so whatever else shows numbers of these must call ensure first.
##
## Health and damage mostly follow from the size and the job of a type, measured in Gun Towers:
## see _measure. A number in their own cells comes before that.
class_name CombatTables
extends RefCounted

const FOLDER: String = "res://resources/combat/"
## Each table, and the folder of the data files it is for. A row is one of the files, by name.
const TABLES: Dictionary = {
	"units": "unit_data",
	"buildings": "building_data",
	"natives": "enemy_data",
	"native_buildings": "native_buildings",
}

## What a column sets: the part, or null for the data itself, and the number in it or in what it
## holds. The third is what an empty cell means; without one, whoever has the part needs a number.
static var _columns: Dictionary = {
	"health": [null, "max_health"],
	"members": [null, "members"],
	"fluids": [null, "fluids", 0.0],
	"damage": [AttackAbility, "damage"],
	"interval": [AttackAbility, "interval"],
	"range": [AttackAbility, "reach"],
	"full_range": [AttackAbility, "full_reach", 0.0],
	"far_share": [AttackAbility, "far_share", 1.0],
	"accuracy": [AttackAbility, "accuracy", 1.0],
	"far_accuracy": [AttackAbility, "far_accuracy", 1.0],
	"strays": [AttackAbility, "strays", 0.0],
	"least_range": [AttackAbility, "least_reach", 0.0],
	"blast_radius": [AttackAbility, "splash", 0.0],
	"blast_edge": [AttackAbility, "splash_edge", 1.0],
	"blast_spent": [AttackAbility, "splash_spent", 0.0],
	"throw_radius": [AttackAbility, "push:radius"],
	"targets": [AttackAbility, "salvo", 1.0],
	"cone": [AttackAbility, "cone", 0.0],
	"goes_through": [AttackAbility, "goes_through", 0.0],
	"rounds": [AttackAbility, "rounds", 0.0],
	"reload": [AttackAbility, "reload", 0.0],
	"to_medium": [AttackAbility, "against_medium", 1.0],
	"to_heavy": [AttackAbility, "against_heavy", 1.0],
	"near_to_medium": [AttackAbility, "close_against_medium", 1.0],
	"near_to_heavy": [AttackAbility, "close_against_heavy", 1.0],
	"against_buildings": [AttackAbility, "against_buildings", 1.0],
	"close_damage": [AttackAbility, "at_close:damage"],
	"close_interval": [AttackAbility, "at_close:interval"],
	"close_range": [AttackAbility, "at_close:reach"],
	"close_throw_radius": [AttackAbility, "at_close:push:radius"],
	"burst_damage": [BurstAbility, "damage"],
	"burst_radius": [BurstAbility, "radius"],
	"burst_throw_radius": [BurstAbility, "push:radius"],
	"stomp_damage": [StompAbility, "damage"],
	"stomp_interval": [StompAbility, "interval"],
	"stomp_radius": [StompAbility, "radius"],
	"stomp_throw_radius": [StompAbility, "push:radius"],
	"heal_amount": [MendAbility, "amount"],
	"heal_interval": [MendAbility, "interval"],
	"heal_radius": [MendAbility, "radius"],
	"shield_share": [ShieldAbility, "share"],
	"shield_radius": [ShieldAbility, "radius"],
	"speed": [MoveAbility, "speed"],
}
## Numbers that can't be 0, because something is divided by them or would never die.
const ABOVE_ZERO: Array[String] = [
	"health", "members", "interval", "close_interval", "stomp_interval", "heal_interval",
	"worth", "siege_time"]
## What the size and the job say if the cell is empty.
const MEASURED: Array[String] = ["health", "damage", "fluids"]
## The types of damage in the tables, in the order of ArmorAbility.Damage, and the kinds of armor,
## in that of ArmorAbility.Kind.
const DAMAGE_TYPES: Array[String] = ["generic", "piercing", "explosive", "slash", "pierce", "crush"]
const ARMOR_TYPES: Array[String] = ["light", "medium", "heavy", "building"]
## What the types in a column are for.
static var _type_columns: Dictionary = {
	"damage_type": [AttackAbility, "types"],
	"close_type": [AttackAbility, "at_close:types"],
	"burst_type": [BurstAbility, "types"],
	"stomp_type": [StompAbility, "types"],
}
## What somebody does in a fight, in the order of EntityData.Role, and how many times its damage an
## attack does to each. Whoever is large counts as that as well.
const ROLES: Array[String] = ["", "swarm", "shock", "line", "shooter", "siege"]
const ROLE_COLUMNS: Array[String] = [
	"", "to_swarm", "to_shock", "to_line", "to_shooters", "to_siege", "to_large"]
## Columns that _measure, _set_armor and _set_role read.
const OTHER_COLUMNS: Array[String] = ["size", "job", "armor_type", "role"]

## What is wrong in the tables, such as "units.csv, mauler, damage: "abc" isn't a number". The
## first one is shown when a run starts.
static var problems := PackedStringArray()

## Keeps the data files in memory, so that everybody who loads one gets the one with the numbers.
static var _data: Dictionary = {}   # EntityData -> true

## The rows of the tables that others refer to: name -> column -> cell.
static var _sizes: Dictionary = {}
static var _jobs: Dictionary = {}
static var _armors: Dictionary = {}
## What everything is measured by: how long a wall stands, and what a Gun Tower does.
static var _wall_health: float = 1.0
static var _tower_per_second: float = 1.0


## Put the numbers in, unless that was done before. A run that goes on keeps the ones it has.
static func ensure() -> void:
	if _data.is_empty():
		apply()


## Read the tables and put their numbers in. Not during a run, because some are kept elsewhere
## by then.
static func apply() -> void:
	problems.clear()
	_sizes = _rows_of("sizes.csv", ["worth", "needs_gap", "likes_gap", "fluids"])
	_jobs = _rows_of("jobs.csv", ["siege_time", "damage_share", "heavier"])
	_armors = _rows_of("armor.csv", DAMAGE_TYPES + ["closes", "holds", "shares"])
	for kind: String in ARMOR_TYPES:
		if not _armors.has(kind):
			problems.append("armor.csv: \"%s\" has no row" % kind)
			_armors[kind] = {}
	var buildings := _rows_of("buildings.csv", [])
	var tower: Dictionary = buildings.get("tower", {})
	_wall_health = maxf(float(buildings.get("wall", {}).get("health", "1")), 1.0)
	_tower_per_second = maxf(float(tower.get("damage", "1")), 0.1) / maxf(
		float(tower.get("interval", "1")), 0.1)
	for table: String in TABLES:
		_apply_table(table + ".csv", "res://resources/%s/" % TABLES[table])
	for problem: String in problems:
		push_error("Combat tables: " + problem)


## How much more or less, in percent, these types of damage do to somebody with the usual armor of a
## kind. Several types share the damage equally.
static func extra_damage(types: PackedInt32Array, kind: ArmorAbility.Kind) -> int:
	if types.is_empty():
		return 0
	var less := 0.0
	for type: int in types:
		less += float(_armors[ARMOR_TYPES[kind]].get(DAMAGE_TYPES[type], "0"))
	return roundi(-less / types.size())


## A table that others refer to. The numbers in these columns must be there.
static func _rows_of(table: String, numbers: Array) -> Dictionary:
	var result: Dictionary = {}
	var file := FileAccess.open(FOLDER + table, FileAccess.READ)
	if file == null:
		problems.append("%s can't be read" % table)
		return result
	var header := _cells(file.get_csv_line())
	while not file.eof_reached():
		var cells := _cells(file.get_csv_line())
		if cells[0] == "":
			continue
		var row := _row(header, cells)
		for column: String in numbers:
			var cell: String = row.get(column, "")
			if not cell.is_valid_float() or column in ABOVE_ZERO and cell.to_float() <= 0.0:
				problems.append("%s, %s, %s: \"%s\" isn't a number that fits" % [
					table, cells[0], column, cell])
				row[column] = "1"
		result[cells[0]] = row
	return result


static func _row(header: PackedStringArray, cells: PackedStringArray) -> Dictionary:
	var result: Dictionary = {}
	for i: int in range(header.size()):
		result[header[i]] = cells[i] if i < cells.size() else ""
	return result


static func _apply_table(table: String, folder: String) -> void:
	var file := FileAccess.open(FOLDER + table, FileAccess.READ)
	if file == null:
		problems.append("%s can't be read" % table)
		return
	var header := _cells(file.get_csv_line())
	for i: int in range(1, header.size()):
		if header[i] != "" and not (
			_columns.has(header[i]) or _type_columns.has(header[i]) or header[i] in OTHER_COLUMNS
			or header[i] in ROLE_COLUMNS
			or header[i].trim_prefix("against_") in DAMAGE_TYPES
		):
			problems.append("%s: there is no column \"%s\"" % [table, header[i]])
	var missing := {}
	for name: String in _names_in(folder):
		missing[name] = true
	while not file.eof_reached():
		var cells := _cells(file.get_csv_line())
		if cells[0] == "":
			continue   # an empty line
		if not missing.erase(cells[0]):
			problems.append("%s: \"%s\" is unknown or there twice" % [table, cells[0]])
			continue
		var data := load(folder + cells[0] + ".tres") as EntityData
		_data[data] = true
		var row := _row(header, cells)
		var measured: bool = row.get("size", "") != ""
		var found := PackedStringArray()
		for column: String in header:
			var problem := ""
			if _type_columns.has(column):
				problem = _set_types(data, column, row[column])
			elif _columns.has(column) and not (
				measured and row[column] == "" and column in MEASURED):
				problem = _set_number(data, column, row[column])
			if problem != "":
				found.append("%s: %s" % [column, problem])
		found.append_array(_set_armor(data, row))
		found.append_array(_measure(data, row))
		found.append_array(_set_role(data, row))
		for problem: String in found:
			problems.append("%s, %s, %s" % [table, cells[0], problem])
	for name: String in missing:
		problems.append("%s: \"%s\" has no row" % [table, name])


## Health and damage from the size and the job. A group that is worth one Gun Tower takes a
## wall down in the siege time of the job, and the tower would need as long for the group. What
## the armor of buildings takes off its type of damage is made up for. Returns what is wrong.
static func _measure(data: EntityData, row: Dictionary) -> PackedStringArray:
	data.worth = 0.0
	data.breaks_walls = false
	data.needs_gap = 1
	data.likes_gap = 1
	if row.get("size", "") == "":
		return []
	if not _sizes.has(row["size"]) or not _jobs.has(row.get("job", "")):
		return ["size, job: \"%s, %s\" isn't in sizes.csv and jobs.csv" % [
			row["size"], row.get("job", "")]]
	var size: Dictionary = _sizes[row["size"]]
	var job: Dictionary = _jobs[row["job"]]
	var one := float(size["worth"])
	var siege_time := float(job["siege_time"])
	data.worth = one * (data.members if data is UnitData else 1)
	data.needs_gap = int(size["needs_gap"])
	data.likes_gap = int(size["likes_gap"])
	if row.get("fluids", "") == "":
		data.fluids = int(size["fluids"])
	data.breaks_walls = "yes" in [size.get("breaks_walls", ""), job.get("breaks_walls", "")]
	if row.get("health", "") == "":
		data.max_health = roundf(data.worth * _tower_per_second * siege_time)
	var attack := data.find_part(AttackAbility) as AttackAbility
	if attack != null and row.get("damage", "") == "":
		if attack.types.is_empty():
			return ["damage_type: it needs one, or a number for its damage"]
		var let_through := 0.0
		for type: int in attack.types:
			let_through += 1.0 - float(_armors["building"].get(DAMAGE_TYPES[type], "0")) * 0.01
		attack.damage = snappedf(
			one * _wall_health / siege_time * float(job["damage_share"]) * attack.interval
			/ (let_through / attack.types.size()), 0.01)
	return []


## What it does in a fight, and whom its attack is good against. Returns what is wrong.
static func _set_role(data: EntityData, row: Dictionary) -> PackedStringArray:
	var role := ROLES.find(row.get("role", ""))
	data.role = maxi(role, 0) as EntityData.Role
	var found := PackedStringArray()
	if role < 0:
		found.append("role: \"%s\" is unknown" % row["role"])
	var forces := PackedFloat32Array([1.0])
	var is_any := false
	for column: String in ROLE_COLUMNS.slice(1):
		var cell: String = row.get(column, "")
		if cell != "" and (not cell.is_valid_float() or cell.to_float() < 0.0):
			found.append("%s: \"%s\" isn't a number that fits" % [column, cell])
			cell = ""
		forces.append(cell.to_float() if cell != "" else 1.0)
		is_any = is_any or cell != ""
	var attack := data.find_part(AttackAbility) as AttackAbility
	if attack != null:
		attack.against_roles = forces if is_any else PackedFloat32Array()
	elif is_any:
		found.append("to_...: it has no attack that this is for")
	return found


## Such as "crush+slash". Returns what is wrong, or "".
static func _set_types(data: EntityData, column: String, cell: String) -> String:
	var types := PackedInt32Array()
	for name: String in cell.split("+", false):
		var type := DAMAGE_TYPES.find(name.strip_edges())
		if type < 0:
			return "\"%s\" isn't a type of damage" % name
		types.append(type)
	var holder: Resource = data.find_part(_type_columns[column][0])
	var steps: PackedStringArray = _type_columns[column][1].split(":")
	for i: int in steps.size() - 1:
		holder = holder.get(steps[i]) if holder != null else null
	if holder == null:
		return "" if cell == "" else "it has nothing that this is for"
	if cell == "":
		return "a type of damage is missing"
	holder.set(steps[-1], types)
	return ""


## Returns what is wrong with a cell, or "". Then the number stays what it was, which is the default
## of the part in the first run.
static func _set_number(data: EntityData, column: String, cell: String) -> String:
	var kind: Script = _columns[column][0]
	var steps: PackedStringArray = _columns[column][1].split(":")
	if cell != "" and not cell.is_valid_float():
		return "\"%s\" isn't a number" % cell
	var number := cell.to_float()
	if number < 0.0 or cell != "" and number == 0.0 and column in ABOVE_ZERO:
		return "%s is too low" % cell
	var holder: Resource = data if kind == null else data.find_part(kind)
	for i: int in steps.size() - 1:
		holder = holder.get(steps[i]) if holder != null else null
	if holder == null:
		return "" if cell == "" else "it has nothing that this is for"
	if cell == "":
		if _columns[column].size() < 3:
			return "a number is missing"
		number = _columns[column][2]
	holder.set(steps[-1], roundi(number) if holder.get(steps[-1]) is int else number)
	return ""


## Everything gets the armor of its size, or that of buildings without one. The job can make it a
## kind heavier, and cells of its own change single values. How firmly a unit holds its
## ground comes with it, unless its data file says that itself.
static func _set_armor(data: EntityData, row: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	var kind := ARMOR_TYPES.find(row.get("armor_type", ""))
	if kind < 0:
		if row.get("armor_type", "") != "":
			found.append("armor_type: \"%s\" is unknown" % row["armor_type"])
		kind = ArmorAbility.Kind.BUILDING if data is BuildingData or data is NativeBuildingData else (
			ArmorAbility.Kind.LIGHT)
		if _sizes.has(row.get("size", "")):
			kind = maxi(ARMOR_TYPES.find(_sizes[row["size"]].get("armor_type", "")), 0)
			kind = mini(
				kind + int(_jobs.get(row.get("job", ""), {}).get("heavier", "0")),
				ArmorAbility.Kind.HEAVY)
	var armor := data.find_part(ArmorAbility) as ArmorAbility
	if armor == null:
		armor = ArmorAbility.new()
		data.abilities.append(armor)
	armor.kind = kind as ArmorAbility.Kind
	var usual: Dictionary = _armors[ARMOR_TYPES[kind]]
	armor.shares = int(usual.get("shares", "0"))
	if _sizes.has(row.get("size", "")) and _sizes[row["size"]].get("shares", "") != "":
		armor.shares = int(_sizes[row["size"]]["shares"])
	var against := PackedFloat32Array()
	for type: String in DAMAGE_TYPES:
		var cell: String = row.get("against_" + type, "")
		if cell != "" and not cell.is_valid_float():
			found.append("against_%s: \"%s\" isn't a number" % [type, cell])
			cell = ""
		against.append(float(cell if cell != "" else usual.get(type, "0")) * 0.01)
	armor.against = against
	if data is UnitData and row.get("size", "") != "" and (
		data.find_part(BlockAbility) == null and int(usual.get("closes", "0")) > 0):
		var block := BlockAbility.new()
		block.line_length = int(usual["closes"])
		block.holds = int(usual["holds"])
		block.chases = true
		data.abilities.append(block)
	return found


static func _cells(line: PackedStringArray) -> PackedStringArray:
	var result := PackedStringArray()
	for cell: String in line:
		result.append(cell.trim_prefix("\ufeff").strip_edges())   # Excel can begin with that mark
	return result


## The names of the data files in a folder. In a release they end in .tres.remap.
static func _names_in(folder: String) -> PackedStringArray:
	var result := PackedStringArray()
	for file: String in DirAccess.get_files_at(folder):
		if file.trim_suffix(".remap").ends_with(".tres"):
			result.append(file.trim_suffix(".remap").get_basename())
	return result
