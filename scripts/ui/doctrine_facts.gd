## DoctrineFacts — which doctrines and small modifiers of the faction touch one building or unit, and
## what they come to for it right now. For StatTiles and the HUD. What a doctrine says is in its
## rule; this only adds the numbers that differ from one building or unit to the next.
class_name DoctrineFacts
extends RefCounted

## A longer rule goes on in the next line.
const LINE: int = 58


## Everything that touches a type.
static func touching(data: EntityData) -> Array[FactionAsset]:
	return Progress.assets.filter(func(asset: FactionAsset) -> bool: return asset.touches(data))


## Rows for a Tip: each by its name, and what it comes to now, or else its rule.
static func rows_of(thing: Variant, tower_system: TowerSystem) -> Array:
	var result: Array = []
	for asset: FactionAsset in touching(_data_of(thing)):
		result.append([Tip.Fact.new("", asset.display_name, UiArt.GOLD)])
		var now := now_of(asset, thing, tower_system)
		for line: String in _lines_of(now if now != "" else asset.rule_text()):
			var fact := Tip.Fact.new("", line, UiArt.GREEN if now != "" else UiArt.TEXT_DIM)
			fact.is_small = true
			result.append([fact])
	return result


## What a doctrine comes to for a building or unit at this moment, or "" if it is the same for all.
static func now_of(asset: FactionAsset, thing: Variant, tower_system: TowerSystem) -> String:
	var building := thing as Node3D
	var unit := thing as PlayerUnit
	var weapon: Weapon = unit.weapon if unit != null else tower_system.weapon_of(building)
	var creed := asset.creed
	if creed != null and creed.interest > 0.0:
		return "%d money the next time" % Economy.interest_due()
	if creed != null and creed.offering_damage > 0.0:
		return (
			"+%d%% damage now" % roundi(creed.offering_damage * 100.0)
			if Progress.creed.is_offering() else
			"Nothing until you hold more than %d money" % roundi(creed.offering_from))
	for change: TypeChange in asset.changes:
		if change.adds is AltarAbility and building != null and change.is_for(_data_of(thing)):
			return ""
		if change.adds is AltarAbility and building != null:
			var haste := tower_system.altar_haste_of(building)
			return "Fires %d%% faster now" % roundi(haste * 100.0) if haste > 0.0 else (
				"No Juggernaut stands close enough")
		if change.adds is JoinAbility:
			return (
				"Part of the wall" if BuildGrid.is_spared(building) else "It doesn't touch a wall")
		if change.adds is TrophyAbility:
			return "+%d%% damage and health for %d %s" % [
				roundi(unit.trophies() * 100.0), unit.count.wrecked,
				"building" if unit.count.wrecked == 1 else "buildings"]
		match change.property:
			"kin_haste":
				return "Fires %d%% faster now" % roundi(tower_system.kin_haste_of(building) * 100.0)
			"tally_damage":
				return "+%d%% damage for its %d kills" % [
					roundi(weapon.tally() * 100.0), weapon.count.kills]
			"hoards":
				return "+%d%% damage with the next blast" % roundi(weapon.stored * 100.0)
	return ""


static func _data_of(thing: Variant) -> EntityData:
	return thing.data if thing is PlayerUnit else thing.get_meta("building_data")


static func _lines_of(text: String) -> PackedStringArray:
	var result := PackedStringArray()
	var line := ""
	for word: String in text.split(" ", false):
		if line != "" and line.length() + 1 + word.length() > LINE:
			result.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	result.append(line)
	return result
