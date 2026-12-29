## CombatTables — puts the numbers of the tables in res://resources/combat/ into the data files of
## units, buildings and natives, at the start of every run and before the Handbook is written. The
## README there says what each column means. A number that has a column is only in the table,
## never in the .tres, so whatever else shows numbers of these must call ensure first.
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
	"armor": [ArmorAbility, "amount", 0.0],
	"damage": [AttackAbility, "damage"],
	"interval": [AttackAbility, "interval"],
	"range": [AttackAbility, "reach"],
	"least_range": [AttackAbility, "least_reach", 0.0],
	"blast_radius": [AttackAbility, "splash", 0.0],
	"throw_radius": [AttackAbility, "push:radius"],
	"armor_pierced": [AttackAbility, "pierces", 0.0],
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
	"health", "members", "interval", "close_interval", "stomp_interval", "heal_interval"]

## What is wrong in the tables, such as "units.csv, mauler, damage: "abc" isn't a number". The
## first one is shown when a run starts.
static var problems := PackedStringArray()

## Keeps the data files in memory, so that everybody who loads one gets the one with the numbers.
static var _data: Dictionary = {}   # EntityData -> true


## Put the numbers in, unless that was done before. A run that goes on keeps the ones it has.
static func ensure() -> void:
	if _data.is_empty():
		apply()


## Read the tables and put their numbers in. Not during a run, because some are kept elsewhere
## by then.
static func apply() -> void:
	problems.clear()
	for table: String in TABLES:
		_apply_table(table + ".csv", "res://resources/%s/" % TABLES[table])
	for problem: String in problems:
		push_error("Combat tables: " + problem)


static func _apply_table(table: String, folder: String) -> void:
	var file := FileAccess.open(FOLDER + table, FileAccess.READ)
	if file == null:
		problems.append("%s can't be read" % table)
		return
	var header := _cells(file.get_csv_line())
	for i: int in range(1, header.size()):
		if header[i] != "" and not _columns.has(header[i]):
			problems.append("%s: there is no column \"%s\"" % [table, header[i]])
	var missing := {}
	for name: String in _names_in(folder):
		missing[name] = true
	while not file.eof_reached():
		var row := _cells(file.get_csv_line())
		if row[0] == "":
			continue   # an empty line
		if not missing.erase(row[0]):
			problems.append("%s: \"%s\" is unknown or there twice" % [table, row[0]])
			continue
		var data := load(folder + row[0] + ".tres") as EntityData
		_data[data] = true
		for i: int in range(1, header.size()):
			if _columns.has(header[i]):
				var problem := _set_number(data, header[i], row[i] if i < row.size() else "")
				if problem != "":
					problems.append("%s, %s, %s: %s" % [table, row[0], header[i], problem])
	for name: String in missing:
		problems.append("%s: \"%s\" has no row" % [table, name])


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
	if kind == ArmorAbility:
		_set_armor(data, number)
		return ""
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


## Everything can have armor, so the table alone says who does.
static func _set_armor(data: EntityData, amount: float) -> void:
	var armor := data.find_part(ArmorAbility) as ArmorAbility
	if amount == 0.0:
		data.abilities.erase(armor)
		return
	if armor == null:
		armor = ArmorAbility.new()
		data.abilities.append(armor)
	armor.amount = amount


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
