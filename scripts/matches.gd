## Matches — who beats whom when a unit and the locals of one type meet with equal strength, for
## tooltips and the Handbook. The fights were fought by a script, and resources/combat/matches.csv
## holds how they ended. So it says what happens, with health, armor, speed and bonuses counted in.
class_name Matches
extends RefCounted

const TABLE: String = "matches.csv"
## From how the average fight ends on, from -2 (the unit loses big) to 2 (it wins big).
const STRONG_FROM: float = 1.5
const GOOD_FROM: float = 0.5

static var _ends: Dictionary = {}   # id of a unit -> {id of a native: how it ends}


## Who a unit is good against: [names, ...] of the locals of a civilization, or the names of their
## roles over all of them without one. Only those it beats clearly, or if there are none the others
## that it beats. good is false for whoever is good against it.
static func of_unit(unit: UnitData, good: bool, here: Civilization = null) -> PackedStringArray:
	_read()
	var ends: Dictionary = _ends.get(unit.id, {})
	var by_name: Array = []
	for role: int in range(Civilization.ROLE_NAMES.size()):
		var total := 0.0
		var count := 0
		for path: String in Civilization.ALL if here == null else [here.resource_path]:
			var native := (load(path) as Civilization).who(role)
			if ends.has(native.id):
				total += ends[native.id]
				count += 1
		if count > 0:
			by_name.append([
				Civilization.ROLE_NAMES[role] if here == null else here.who(role).display_name,
				total / count * (1.0 if good else -1.0)])
	return _best(by_name)


## The same for a native: which of the player's units it is good against. Those that can't be had
## any more aren't named.
static func of_native(native: EnemyData, good: bool) -> PackedStringArray:
	_read()
	var by_name: Array = []
	for unit: UnitData in Handbook.files("unit_data"):
		if not unit.is_retired and _ends.get(unit.id, {}).has(native.id):
			by_name.append([
				unit.display_name, _ends[unit.id][native.id] * (-1.0 if good else 1.0)])
	return _best(by_name)


static func _best(by_name: Array) -> PackedStringArray:
	for from: float in [STRONG_FROM, GOOD_FROM]:
		var found := by_name.filter(func(entry: Array) -> bool: return entry[1] >= from)
		if not found.is_empty():
			return PackedStringArray(found.map(func(entry: Array) -> String: return entry[0]))
	return PackedStringArray()


static func _read() -> void:
	if not _ends.is_empty():
		return
	var file := FileAccess.open(CombatTables.FOLDER + TABLE, FileAccess.READ)
	if file == null:
		push_error("%s can't be read" % TABLE)
		return
	var header := file.get_csv_line()
	while not file.eof_reached():
		var cells := file.get_csv_line()
		for i: int in range(1, mini(cells.size(), header.size())):
			if cells[i] != "":
				_ends.get_or_add(header[i], {})[cells[0]] = cells[i].to_float()
