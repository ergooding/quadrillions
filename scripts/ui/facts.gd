## Facts — what a building, unit or attack can do as icons with numbers, for a Tip. Everything
## comes from the parts of the type, with the bonuses and upgrades of now, so nothing here has to be
## kept in step with a text.
class_name Facts
extends RefCounted

const OF_ATTACK: Array[String] = ["heavy_shot", "fast_shot", "far_shot"]


## The rows of a type: its numbers, and what its attack is good and bad against.
static func of(data: EntityData) -> Array[Array]:
	var result: Array[Array] = []
	var attack := AttackAbility.of(data)
	# Those of the attack are first.
	var numbers := numbers_of(data)
	var body: Array = numbers.filter(func(fact: Tip.Fact) -> bool: return fact.icon not in OF_ATTACK)
	if attack != null:
		result.append(numbers.filter(func(fact: Tip.Fact) -> bool: return fact.icon in OF_ATTACK))
	result.append(body)
	if attack != null:
		result.append_array(matches_of_attack(attack))
	if data is UnitData:
		result.append_array(beats(data, Terrain.map.civilization if Terrain.map != null else null))
	return result


## Which locals a unit beats, and which beat it.
static func beats(unit: UnitData, civilization: Civilization) -> Array[Array]:
	var result: Array[Array] = []
	for good: bool in [true, false]:
		var names := Matches.of_unit(unit, good, civilization)
		if names.is_empty():
			continue
		var row: Array = []
		_add(row, "", "Beats" if good else "Loses to", UiArt.GREEN if good else UiArt.RED)
		row.back().is_small = true
		for i: int in range(names.size()):
			_add(row, "", names[i] + ("," if i < names.size() - 1 else ""))
			row.back().is_small = true
		result.append(row)
	return result


## Each number has an icon of its own, so that two types can be compared.
static func numbers_of(data: EntityData) -> Array:
	var result: Array = []
	var attack := AttackAbility.of(data)
	if attack != null:
		var damage := attack.damage * Progress.factor(
			StatBonus.Stat.UNIT_DAMAGE if data is UnitData else StatBonus.Stat.TOWER_DAMAGE)
		# Each member of a squad does it, and each shot of a tower that fires several at once.
		var members := (data as UnitData).members if data is UnitData else attack.salvo
		_add(result, "heavy_shot", damage_text(damage) + (" x%d" % members if members > 1 else ""))
		_add(result, "fast_shot", "%s/s" % rate(attack.mean_interval()))
		if attack.is_ranged():
			_add(result, "far_shot", UiArt.number(attack.reach) if attack.least_reach == 0.0
				else "%s-%s" % [UiArt.number(attack.least_reach), UiArt.number(attack.reach)])
	_add(result, "heart", UiArt.number(
		(data as UnitData).full_health() if data is UnitData
		else (data as BuildingData).full_health() if data is BuildingData else data.max_health))
	var armor := ArmorAbility.of(data)
	if armor != null and armor.kind != ArmorAbility.Kind.BUILDING:
		_add(result, "plate", ArmorAbility.KIND_NAMES[armor.kind])
	var move := MoveAbility.of(data)
	if move != null:
		_add(result, "boots", UiArt.number(move.speed))
	if data is BuildingData:
		var income := Economy.income_per_minute(data)
		for type: String in income:
			_add(result, type, "+%d/min" % roundi(income[type]), UiArt.GREEN)
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		_add(result, Economy.SUPPLIES, "+%d" % supplies.amount, UiArt.GREEN)
	var govern := GovernAbility.of(data)
	if govern != null:
		_add(result, "government", str(govern.policy_slots))
	return result


## Each way of doing damage besides the attack, as [name, damage, note, types of damage]. factor is
## what research and policies multiply the damage with.
static func other_ways(parts: Array[Ability], factor: float) -> Array[Array]:
	var result: Array[Array] = []
	for part: Ability in parts:
		if part is AttackAbility and (part as AttackAbility).at_close != null:
			var close := (part as AttackAbility).at_close
			result.append(["Up close", close.damage * factor, "%s/s" % rate(close.interval), close.types])
		elif part is StompAbility:
			var stomp := part as StompAbility
			result.append(["Stomp", stomp.damage * factor, "every %ss, area %s" % [
				UiArt.number(stomp.interval), UiArt.number(stomp.radius)], stomp.types])
		elif part is BurstAbility:
			var burst := part as BurstAbility
			result.append(["Burst", burst.damage * factor,
				"when it dies, area %s" % UiArt.number(burst.radius), burst.types])
		elif part is LandingAbility:
			var landing := part as LandingAbility
			result.append(["Landing", landing.damage * factor, "off a cliff%s" % (
				"" if landing.push == null else ", area %s" % UiArt.number(landing.push.radius)),
				LandingAbility.TYPES])
		elif part is ThornsAbility and (part as ThornsAbility).damage > 0.0:
			result.append(["Thorns", (part as ThornsAbility).damage * factor,
				"to whoever strikes it", ThornsAbility.TYPES])
	return result


## Damage as text. Large numbers don't need a fraction.
static func damage_text(damage: float) -> String:
	return str(roundi(damage)) if damage >= 100.0 else UiArt.number(damage)


## What is different at the next level of a building.
static func changes(now: EntityData, next: EntityData) -> Array:
	var before: Dictionary = {}
	for fact: Tip.Fact in numbers_of(now):
		before[fact.icon] = fact.text
	var result: Array = []
	for fact: Tip.Fact in numbers_of(next):
		if not before.has(fact.icon):
			_add(result, fact.icon, fact.text, UiArt.GREEN)
		elif before[fact.icon] != fact.text:
			_add(result, fact.icon, "%s > %s" % [before[fact.icon], fact.text], UiArt.GREEN)
	return result


## What an attack is good and bad against, and a second row for up close if that is different there.
static func matches_of_attack(attack: AttackAbility) -> Array[Array]:
	var result: Array[Array] = []
	var matches := matches_of(attack.types, attack)
	if not matches.is_empty():
		result.append(matches)
	if attack.is_better_close():
		var close: Array = []
		_add(close, "far_shot", "within %s" % UiArt.number(attack.full_reach))
		result.append(close + matches_of(attack.types, attack, true))
	return result


## Which kinds of armor these types of damage do more or less to. With an attack, what that does more
## or less to them counts too, and for is_close what it does up close.
static func matches_of(
		types: PackedInt32Array, attack: AttackAbility = null, is_close: bool = false) -> Array:
	var result: Array = []
	for kind: int in [ArmorAbility.Kind.LIGHT, ArmorAbility.Kind.MEDIUM, ArmorAbility.Kind.HEAVY]:
		var more := CombatTables.extra_damage(types, kind)
		if attack != null:
			var force := attack.force_against(kind)
			if is_close:
				force *= attack.close_force_against(kind)
			more = roundi((100.0 + more) * force) - 100
		if more != 0:
			_add(result, "" if not result.is_empty() else "plate",
				"%s %+d%%" % [ArmorAbility.KIND_NAMES[kind], more],
				UiArt.GREEN if more > 0 else UiArt.RED)
			result.back().is_small = true
	return result


## Attacks in a second, as text.
static func rate(interval: float) -> String:
	var per_second := 1.0 / interval
	return str(snappedf(per_second, 0.1 if per_second >= 1.0 else 0.01)).trim_suffix(".0")


## What must be there before something can be had: each with a padlock, and a technology with the
## building that finds it out.
static func add_needs(tip: Tip, level: int, building: BuildingData, tech: TechData) -> void:
	if Progress.level_problem(level) != "":
		tip.add_problem("Town Hall level %d" % level)
	if Progress.building_problem(building) != "":
		tip.add_problem(building.display_name)
	if Progress.tech_problem(tech) != "":
		add_tech(tip, tech)


static func add_tech(tip: Tip, tech: TechData) -> void:
	var row: Array = [Tip.Fact.new("lock", tech.display_name, UiArt.RED)]
	var place := Progress.place_of(tech)
	if place != null:
		_add(row, "", "at %s" % place.display_name, UiArt.TEXT_DIM)
		row.back().is_small = true
	tip.add_row(row)


static func _add(to: Array, icon: String, text: String, color: Color = UiArt.TEXT) -> void:
	to.append(Tip.Fact.new(icon, text, color))
