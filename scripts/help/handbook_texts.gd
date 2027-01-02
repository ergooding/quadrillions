## HandbookTexts — writes the Handbook's article about a type from its data file, and from
## those of the types that have to do with it.
class_name HandbookTexts
extends RefCounted


## types is everything there is, as folder -> Array of data.
static func create(data: Resource, types: Dictionary) -> HandbookArticle:
	var result := HandbookArticle.new()
	result.title = data.get("display_name")
	var description: Variant = data.get("description")
	result.summary = description if description != null else ""
	if data is EntityData:
		result.add("Story", data.story)
		_add_price(result, data)
	if data is BuildingData:
		result.subject = data
		_add_building(result, data, types)
	elif data is UnitData:
		result.subject = data
		_add_unit(result, data, types)
	elif data is EnemyData:
		result.subject = data
		_add_enemy(result, data, types)
	elif data is Civilization:
		var civilization := data as Civilization
		result.add("How it fights", civilization.tactics)
		result.add("What helps", civilization.answer.left(1).to_upper() + civilization.answer.substr(1))
		result.add("Who fights for it", _names(civilization.people))
		result.add("What it builds", _names(civilization.buildings))
	elif data is NativeGroup:
		_add_native_group(result, data)
	elif data is TechData:
		_add_tech(result, data, types)
	elif data is DecreeData:
		var decree := data as DecreeData
		result.add("Effect", decree.effect_text() + ".")
		result.add("Rules", "%s, issued through the government of the Town Hall%s." % [
			"A policy, which stays in force until you take it back" if decree.is_policy
			else "Happens at once, and again after %d seconds" % int(decree.cooldown),
			", from its level %d on" % decree.needs_level if decree.needs_level > 1 else ""
		])
		if decree.is_policy:
			result.add("Growth", (
				"What it gives grows every %d minutes in force, up to step %d. What it takes stays the same. Taking it back loses its steps."
				% [roundi(decree.step_time / 60.0), decree.most_steps]))
	elif data is MissionData:
		var mission := data as MissionData
		result.summary = mission.brief()
		result.add("Mode", "%s. %s" % [mission.mode.display_name, mission.mode.description])
		if mission.goals.any(func(goal: MissionGoal) -> bool: return goal is ExportGoal):
			result.add("Further out", "Worlds in the outer rings ask for less to be sent to orbit: %s of it, from the outermost ring inwards." % (
				_shares((load(Campaign.RECIPE) as CampaignRecipe).shipping_by_ring)))
		if not mission.reward.is_empty():
			result.add("Reward", "%s, for the stockpile in orbit." % _amounts(mission.reward))
		var worlds: Array = types.world_types.filter(
			func(world: WorldType) -> bool: return mission in world.missions)
		if not worlds.is_empty():
			result.add("Found on", _names(worlds))
		elif mission in (load(Campaign.RECIPE) as CampaignRecipe).uprisings:
			result.add("Found on", "Worlds you hold, when their locals rise up.")
	elif data is WorldType:
		_add_world(result, data)
	elif data is FactionAsset:
		var asset := data as FactionAsset
		result.add("Effect", asset.effect_text() + ".")
		if asset.needs_text() != "":
			result.add("Elements", asset.needs_text())
		if not asset.cost.is_empty():
			result.add("Costs", "%s, out of the stockpile in orbit." % _amounts(asset.cost))
		elif asset.school != FactionAsset.School.NONE:
			result.add("School", FactionAsset.SCHOOL_NAMES[asset.school])
			if asset.most_picks > 1:
				result.add("Again", "It can come up %d times, and adds up. At the most: %s." % [
					asset.most_picks, asset.at_pick(asset.most_picks).effect_text()])
	return result


static func _add_price(result: HandbookArticle, data: EntityData) -> void:
	var parts := PackedStringArray()
	if not data.cost.is_empty():
		parts.append(_amounts(data.cost))
	if data is UnitData:
		parts.append("supplies for %d" % (data as UnitData).population)
	if data is BuildingData and (data as BuildingData).intelligence > 0:
		parts.append("%d Intelligence" % (data as BuildingData).intelligence)
	if data is BuildingData and not data.cost.is_empty():
		parts.append("%s seconds" % _number((data as BuildingData).build_time))
	elif data is UnitData:
		parts.append("%s seconds" % _number((data as UnitData).train_time))
	elif data is TechData:
		parts.append("%s seconds" % _number((data as TechData).research_time))
	result.add("Costs", ", ".join(parts))
	var upkeep := UpkeepAbility.of(data)
	if upkeep != null:
		result.add("Upkeep", "%s a minute." % _amounts(upkeep.per_minute))
	var needs := PackedStringArray()
	if data.needs_tech != null:
		needs.append(data.needs_tech.display_name)
	if data.needs_building != null:
		needs.append(data.needs_building.display_name)
	if data.needs_level > 0:
		needs.append("Town Hall level %d" % data.needs_level)
	result.add("Needs", ", ".join(needs))


static func _add_building(result: HandbookArticle, data: BuildingData, types: Dictionary) -> void:
	result.add("Numbers", _numbers(data))
	var train := TrainAbility.of(data)
	if train != null:
		result.add("Trains", _names(train.units))
		result.add("Queue", "Up to %d units" % train.queue_size)
	var research := ResearchAbility.of(data)
	if research != null and research.tree != null:
		result.add("Research", _names(research.tree.techs))
	var govern := GovernAbility.of(data)
	if govern != null:
		result.add("Government", "Policies in force at once: %d. All decrees: %s" % [
			govern.policy_slots, _names(govern.decrees)
		])
		result.add("Elements", "Towers can have %s" % (
			"none yet" if govern.element_slots == 0 else "%d different one%s at a time" % [
				govern.element_slots, "" if govern.element_slots == 1 else "s"]))
	var improvements := PackedStringArray()
	for what: ImprovementData in data.improvements:
		var steps := PackedStringArray()
		for step: ImprovementStep in what.steps:
			steps.append("%s for %s%s%s" % [
				step.describe() if step.element == null
				else "%s (%s)" % [step.describe(), ", ".join(step.element.lines())],
				_amounts(step.cost),
				", after %s" % step.needs_tech.display_name if step.needs_tech != null else "",
				", from Town Hall level %d on" % step.needs_level if step.needs_level > 0 else ""
			])
		improvements.append("- %s: %s" % [what.display_name, "; ".join(steps)])
	result.add("Upgrades", "\n".join(improvements))
	result.add("Can become", _names(data.upgrades))
	result.add("Can carry", _names(data.can_carry))
	result.add("Fits on top of", _names(types.building_data.filter(
		func(other: BuildingData) -> bool: return data in other.can_carry)))
	result.add("Upgraded from", _names(types.building_data.filter(
		func(other: BuildingData) -> bool: return data in other.upgrades)))


static func _add_unit(result: HandbookArticle, data: UnitData, types: Dictionary) -> void:
	result.add("Numbers", _numbers(data))
	var trainers: Array[BuildingData] = []
	for building: BuildingData in types.building_data:
		var train := TrainAbility.of(building)
		# The later levels of a building train the same.
		var is_first: bool = trainers.all(
			func(other: BuildingData) -> bool: return other.id != building.id)
		if train != null and data in train.units and is_first:
			trainers.append(building)
	result.add("Trained at", _names(trainers))
	var steps := PackedStringArray()
	for upgrade: UnitUpgradeData in data.upgrades:
		var effect := upgrade.effect_text()
		steps.append("- %s.%s%s Costs %s%s.%s" % [
			upgrade.level_name(), " " + upgrade.description if upgrade.description != "" else "",
			" %s." % effect if effect != "" else "", _amounts(upgrade.cost),
			", after " + upgrade.tech_names() if upgrade.tech_names() != "" else "",
			" You have this." if Progress.knows(upgrade.id) else ""
		])
	if not steps.is_empty():
		var places: Array = types.building_data.filter(
			func(building: BuildingData) -> bool: return building.id == data.upgrades_at)
		result.add("Upgrades", "Researched %s, one after the other. They count for all of them, also for those that are out there.\n%s" % [
			"where it is trained" if places.is_empty() else "at the %s" % _names(places),
			"\n".join(steps)])


static func _add_enemy(result: HandbookArticle, data: EnemyData, types: Dictionary) -> void:
	result.add("Numbers", _numbers(data))
	for civilization: Civilization in types.civilizations:
		if data in civilization.people:
			result.add("Fights for", "%s. %s." % [
				civilization.display_name, Civilization.ROLE_NAMES[civilization.people.find(data)]])
		elif data is NativeBuildingData and data in civilization.buildings:
			result.add("Built by", civilization.display_name)
	var crew := CrewAbility.of(data)
	if crew != null:
		result.add("Crew", "%d x %s, who get out when it is destroyed" % [
			crew.count, crew.enemy.display_name])
	var choices := PackedStringArray()
	for choice: LootChoice in data.loot_choices:
		choices.append(_amounts(choice.amounts))
	result.add("Yields", "%s%s." % [
		_amounts(data.loot), ", and one of: %s" % ", ".join(choices) if not choices.is_empty() else ""
	])


static func _add_native_group(result: HandbookArticle, data: NativeGroup) -> void:
	result.summary = data.description + " Locals like these hold a post out in the world. They guard their territory, which has an orange outline once you have found it, and never join a wave."
	result.add("Locals", ", ".join(data.members.map(func(member: GroupMember) -> String:
		return "%d x %s" % [member.count, Civilization.ROLE_NAMES[member.role].to_lower()])))


static func _add_tech(result: HandbookArticle, data: TechData, types: Dictionary) -> void:
	if not data.bonuses.is_empty():
		result.add("Effect", _sentence(StatBonus.describe_all(data.bonuses)))
	result.add("Researched at", _names(types.building_data.filter(
		func(building: BuildingData) -> bool:
			var research := ResearchAbility.of(building)
			return research != null and research.tree != null and data in research.tree.techs)))
	result.add("Needs", _names(data.requires))
	var unlocked: Array = types.building_data + types.unit_data
	result.add("Unlocks", _names(unlocked.filter(
		func(other: EntityData) -> bool: return other.needs_tech == data)))
	result.add("Leads to", _names(types.tech_data.filter(
		func(other: Resource) -> bool: return other is TechData and data in other.requires)))


static func _add_world(result: HandbookArticle, data: WorldType) -> void:
	result.add("Its waves", ", ".join(_roles_of(data)))
	result.add("Missions", _names(data.missions))
	if not data.yields.is_empty():
		result.add("Yields", "%s every cycle, once it is held." % _amounts(data.yields))


## Which roles natives have in the waves of a kind of world.
static func _roles_of(world: WorldType) -> PackedStringArray:
	var result := PackedStringArray([Civilization.ROLE_NAMES[world.waves.plain.role]])
	for option: WaveOption in world.waves.options:
		result.append(Civilization.ROLE_NAMES[option.role].to_lower())
	return result


## What a building, unit or native does, in numbers.
static func _push_line(push: Push) -> String:
	if push.arc < 360.0:
		return "Throws whom it hits, unless they are too heavy"
	return "Throws everybody within %s who isn't too heavy, on both sides" % _number(push.radius)


static func _attack_line(attack: AttackAbility) -> String:
	return "%s %s%s every %s seconds, at a range of %s%s%s" % [
		"Blasts everybody in front of it for" if attack.is_sweep() and attack.look != null
		else "Sweeps everybody in front of it for" if attack.is_sweep() else "Damage",
		_number(attack.damage),
		"" if attack.types.is_empty() else " " + ArmorAbility.describe(attack.types),
		_number(attack.interval), _number(attack.reach),
		", but not closer than %s" % _number(attack.least_reach) if attack.least_reach > 0.0 else "",
		", after winding up for %s seconds" % _number(attack.wind_up) if attack.wind_up > 0.0 else ""
	]


## What ground somebody crosses, and how fast.
static func _travel_line(travel: Travel) -> String:
	var parts := PackedStringArray()
	for id: String in travel.paces:
		var share: float = travel.paces[id]
		var ground := (load("res://resources/terrain/%s.tres" % id) as TerrainType).display_name.to_lower()
		parts.append("not over %s" % ground if share == 0.0 else "%s at %d%% of its speed%s" % [
			"through water" if id == "lake" else "over " + ground, roundi(share * 100.0),
			", up to %s high" % ("one level" if travel.climbs < 5.0 else "two levels") if (
				travel.climbs > 0.0 and share < 1.0 and ground == "cliff") else (
				", up to %s deep" % _number(travel.wades) if id == "lake" else "")])
	for id: String in travel.breaks:
		var thing := (load("res://resources/scenery/%s.tres" % id) as SceneryData).display_name.to_lower()
		parts.append("through %s at %d%%, which it tramples down for good" % [
			thing, roundi(travel.breaks[id] * 100.0)])
	return "Moves %s%s%s" % [
		travel.display_name.to_lower(),
		", and needs a gap of %d cells" % travel.width if travel.width > 1 else "",
		": %s" % ", ".join(parts) if not parts.is_empty() else ""]


## What units do by themselves; see UnitTraits.
static func _trait_lines(data: EntityData) -> PackedStringArray:
	var lines := PackedStringArray()
	var notice := NoticeAbility.of(data)
	if notice != null:
		lines.append("Locals notice it from %s times as far as others" % _number(notice.distance))
		if notice.patience != 1.0:
			lines.append("They go on after it for %s times as long" % _number(notice.patience))
	var leech := LeechAbility.of(data)
	if leech != null:
		lines.append("Gets %d%% of the health of whatever it kills" % roundi(leech.share * 100.0))
	var pack := PackAbility.of(data)
	if pack != null:
		lines.append("Does %d%% more damage for each other %s within %s, for up to %d" % [
			roundi(pack.damage * 100.0), data.display_name, _number(pack.radius), pack.most])
	var frenzy := FrenzyAbility.of(data)
	if frenzy != null:
		lines.append("Attacks faster the more it is hurt, by up to %d%%" % roundi(frenzy.faster * 100.0))
	var aura := AuraAbility.of(data)
	if aura != null:
		lines.append_array(_effect_lines(aura.effect, "Whoever is within %s" % _number(aura.radius)))
	var decoy := DecoyAbility.of(data)
	if decoy != null:
		lines.append("When hit, leaves a double for %s seconds, once every %s" % [
			_number(decoy.lasts), _number(decoy.interval)])
	var rise := RiseAbility.of(data)
	if rise != null:
		lines.append("Gets up once after it is killed, with %d%% health" % roundi(rise.share * 100.0))
	var landing := LandingAbility.of(data)
	if landing != null:
		lines.append("Coming off a cliff it throws locals within %s, for %s damage" % [
			_number(landing.push.radius), _number(landing.damage)])
	return lines


## What a hit or an aura does besides damage. who is the start of each line.
static func _effect_lines(effect: HitEffect, who: String) -> PackedStringArray:
	var lines := PackedStringArray()
	if effect.slows > 0.0:
		lines.append("%s is %d%% slower for %s seconds" % [
			who, roundi(effect.slows * 100.0), _number(effect.slow_time)])
	if effect.marks > 0.0:
		lines.append("%s takes %d%% more damage for %s seconds" % [
			who, roundi(effect.marks * 100.0), _number(effect.mark_time)])
	if effect.corrodes > 0.0:
		lines.append("%s loses %d%% of its armor" % [who, roundi(effect.corrodes * 100.0)])
	if effect.stuns > 0.0:
		lines.append("%s is stunned for %s seconds, if it is large" % [who, _number(effect.stuns)])
	if effect.pulls > 0.0:
		lines.append("%s is dragged up to %s closer" % [who, _number(effect.pulls)])
	if effect.frightens > 0.0:
		lines.append("%s runs away for %s seconds, if it is small" % [who, _number(effect.frightens)])
	return lines


static func _numbers(data: EntityData) -> String:
	var lines := PackedStringArray(["Health %s" % _number(
		(data as UnitData).full_health() if data is UnitData else data.max_health)])
	if data is UnitData and data.members > 1:
		lines[0] += ", shared by %d members, who attack one by one" % data.members
	var block := BlockAbility.of(data)
	if block != null and data is UnitData and block.is_on_order:
		lines.append("Can form a shield wall: then it closes one cell, holds up to %d locals at a time, never leaves its place by itself, and walks at %d%% of its speed" % [
			block.holds, roundi(block.wall_pace * 100.0)])
	elif block != null and data is UnitData:
		lines.append("Closes %s to locals: at once where you send it, and after %s seconds where it stops by itself" % [
			"one cell" if block.cell_count() == 1 else "up to %d cells" % block.cell_count(),
			_number(block.settle_time)
		])
		lines.append("Holds up to %d locals at a time, while the rest go around it" % block.holds)
	var attack := AttackAbility.of(data)
	if attack != null:
		lines.append(_attack_line(attack))
		if attack.at_close != null:
			lines.append("Up close: %s" % _attack_line(attack.at_close).to_lower())
		if attack.weakens():
			lines.append("Does all of its damage up to %s cells away, and less and less beyond, down to %d%% at the end of its range" % [
				_number(attack.full_reach), roundi(attack.far_share * 100.0)])
		if attack.may_miss():
			lines.append("%s with a chance of %d%%%s, and less and less beyond, down to %d%% at the end of its range" % [
				"Hits" if attack.splash <= 0.0 else "Hits each local in its blast",
				roundi(attack.accuracy * 100.0),
				" up to %s cells away" % _number(attack.full_reach) if attack.full_reach > 0.0
				else " right in front of it", roundi(attack.far_accuracy * 100.0)])
			if attack.splash <= 0.0:
				lines.append("A miss hits somebody else close to the target, if anybody is there")
		if attack.strays > 0.0:
			lines.append("Comes down anywhere within %s cells of its target, however close that is" % _number(
				attack.strays))
		if attack.is_better_close():
			lines.append("Within those %s cells it does %s times its damage to medium and %s times to heavy armor, before the armor counts" % [
				_number(attack.full_reach), _number(attack.close_against_medium),
				_number(attack.close_against_heavy)])
		if attack.splash > 0.0:
			lines.append("Hits everything within %s of its target" % _number(attack.splash))
		if attack.splash > 0.0 and attack.splash_edge < 1.0:
			lines.append("Does less further from the target, down to %d%% at the edge" % roundi(
				attack.splash_edge * 100.0))
		if attack.splash > 0.0 and attack.splash_spent > 0.0:
			lines.append("Does %d%% less with everybody it has hit, so a dense crowd stops it" % roundi(
				attack.splash_spent * 100.0))
		if attack.push != null:
			lines.append(_push_line(attack.push))
		if attack.is_lobbed:
			lines.append("Shoots in a high arc, over cliffs")
		if attack.against_buildings != 1.0:
			lines.append("Does %s times the damage to the locals' buildings" % _number(attack.against_buildings))
		if attack.line > 0.0:
			lines.append("Hits everybody in the line of its shot")
		if attack.goes_through > 0.0:
			lines.append("Its shot goes on through those in line behind its target, with %d%% of its damage left each time" % roundi(
				attack.goes_through * 100.0))
		if attack.builds_up > 0.0:
			lines.append("Does more damage the longer it stays on one target, up to %s times as much" % _number(attack.most_built_up))
		if attack.salvo > 1:
			lines.append("Hits %d locals at once" % attack.salvo if attack.cone <= 0.0
				else "Fires %d shots at once, all within %s degrees" % [
					attack.salvo, _number(attack.cone)])
		if attack.rounds > 0:
			lines.append("Fires %d times in a row, and then loads for %s seconds" % [
				attack.rounds, _number(attack.reload)])
		if attack.against_medium != 1.0 or attack.against_heavy != 1.0:
			lines.append("Does %d%% of its damage to medium and %d%% to heavy armor, before the armor counts" % [
				roundi(attack.against_medium * 100.0), roundi(attack.against_heavy * 100.0)])
		if attack.on_hit != null:
			lines.append_array(_effect_lines(attack.on_hit, "Whoever it hits"))
		if attack.ignites > 0.0:
			lines.append("Can start a fire, and set those it hits on fire")
	var armor := ArmorAbility.of(data)
	if armor != null:
		if armor.kind != ArmorAbility.Kind.BUILDING:
			lines.append("%s armor. It takes %s" % [
				ArmorAbility.KIND_NAMES[armor.kind], armor.summary()])
		if armor.standing > 0.0:
			lines.append("Armor takes %d%% more off every hit while it closes the way" % roundi(
				armor.standing * 100.0))
	if data.breaks_walls:
		lines.append("Can break a wall alone")
	if data is EnemyData and data.needs_gap > 1:
		lines.append("Needs a gap of %d cells between buildings, and breaks a wider one if there is none" % data.needs_gap)
	elif data is EnemyData and data.likes_gap > 1:
		lines.append("Fits through a gap of one cell, but rather takes one of %d if it isn't much further" % data.likes_gap)
	var shield := ShieldAbility.of(data)
	if shield != null:
		lines.append("Takes %d%% off direct shots at %s within %s. Several add up to %d%% at most. Shells, explosions and blows get through" % [
			roundi(shield.share * 100.0), "those behind it" if shield.is_behind_only else "others",
			_number(shield.radius), roundi(ShieldAbility.MOST * 100.0)])
	var charge := ChargeAbility.of(data)
	if charge != null:
		lines.append("After %s cells straight on it is %s times as fast, and its first blow does %s times the damage" % [
			_number(charge.run_up), _number(charge.faster), _number(charge.blow)])
	var thorns := ThornsAbility.of(data)
	if thorns != null and thorns.damage > 0.0:
		lines.append("Whoever hits it by hand takes %s damage" % _number(thorns.damage))
	var mend := MendAbility.of(data)
	if mend != null:
		lines.append("Heals %s every %s seconds within %s" % [
			_number(mend.amount), _number(mend.interval), _number(mend.radius)
		])
		if mend.for_fallen > 0.0:
			lines.append("Brings back those a squad has lost %s times as fast" % _number(1.0 + mend.for_fallen))
		if mend.buildings > 0.0:
			lines.append("Gives buildings there %s health each time" % _number(mend.buildings))
	var burst := BurstAbility.of(data)
	if burst != null:
		lines.append("Bursts for %s damage within %s%s" % [
			_number(burst.damage), _number(burst.radius), ", and starts a fire" if burst.ignites else ""
		])
	if burst != null and burst.burns > 0.0:
		lines.append("Leaves the ground burning for %s seconds" % _number(burst.burns))
	if burst != null and burst.seeds > 0:
		lines.append("Leaves %d smaller bursts behind" % burst.seeds)
	if burst != null and burst.push != null:
		lines.append(_push_line(burst.push))
	lines.append_array(_trait_lines(data))
	var stomp := StompAbility.of(data)
	if stomp != null:
		lines.append("Stamps on locals within %s for %s damage, every %s seconds at most%s" % [
			_number(stomp.radius), _number(stomp.damage), _number(stomp.interval),
			", and throws them" if stomp.push != null else ""
		])
	var move := MoveAbility.of(data)
	if move != null:
		lines.append("Speed %s" % _number(move.speed))
		if move.travel != null:
			lines.append(_travel_line(move.travel))
	var sight := SightAbility.of(data)
	if sight != null:
		lines.append("Sees %s cells far" % _number(sight.radius))
	var elevator := ElevatorAbility.of(data)
	if elevator != null:
		lines.append("Carries up to %d of your people up or down a cliff at a time, or one thing wider than a cell. No cliff is too high for it" % elevator.room)
	var send := SendAbility.of(data)
	if send != null:
		lines.append("Waves come from it")
	var guard := GuardAbility.of(data)
	if guard != null:
		lines.append("Lets out %d x %s every %s seconds, up to %d at a time" % [
			guard.count, guard.enemy.display_name, _number(guard.interval), guard.most])
	var income := IncomeAbility.of(data)
	if income != null:
		var per_minute: Dictionary = {}   # one delivery can be a fraction
		for type: String in income.amounts:
			per_minute[type] = roundi(income.amounts[type] * 60.0 / income.interval)
		lines.append("Brings in %s a minute%s" % [
			_amounts(per_minute),
			", and less for every further one" if income.falloff < 1.0 else ""
		])
	var extract := ExtractAbility.of(data)
	if extract != null:
		lines.append("Takes in %s" % Economy.display_name(extract.resource).to_lower())
		if extract.worker != null:
			lines.append("Comes with a %s" % extract.worker.display_name)
	var gather := GatherAbility.of(data)
	if gather != null:
		lines.append("Gathers %d %s in %s seconds at first, and carries them back" % [
			gather.batch, Economy.display_name(gather.resource).to_lower(), _number(gather.work_time)
		])
	var supplies := SuppliesAbility.of(data)
	if supplies != null:
		lines.append("Provides %d supplies" % supplies.amount)
	var intelligence := IntelligenceAbility.of(data)
	if intelligence != null:
		lines.append("Provides %d Intelligence, for as many towers" % intelligence.amount)
	var territory := TerritoryAbility.of(data)
	if territory != null:
		lines.append("Lets you build within %s cells" % _number(territory.radius))
	var orbit := OrbitAbility.of(data)
	if orbit != null:
		lines.append("Moves %d of a resource every %s seconds, for %s" % [
			orbit.capacity, _number(orbit.interval), _amounts(orbit.fee)
		])
	return "- " + "\n- ".join(lines)


static func _shares(shares: PackedFloat32Array) -> String:
	var parts := PackedStringArray()
	for share: float in shares:
		parts.append("%d%%" % roundi(share * 100.0))
	return ", ".join(parts)


static func _amounts(amounts: Dictionary) -> String:
	return Economy.describe(amounts)


static func _names(things: Array) -> String:
	return ", ".join(things.map(func(thing: Resource) -> String: return thing.get("display_name")))


static func _sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1) + "."


static func _number(value: float) -> String:
	return String.num(value, 2)
