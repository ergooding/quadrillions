## Element — fire, cold, lightning, poison: what an attack or the spikes of a wall can be imbued with.
## Whatever names one does what it says here: AttackAbility.elements, ThornsAbility.elements and
## ImprovementStep.element. HordeManager and HardGround see to it. Nothing asks which element it is,
## so a new one is a new file.
##
## Who resists it isn't here, but follows from what somebody is made of: see Substance.
class_name Element
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## Of its shots, its bolts, and the tips of spikes.
@export var color: Color = Color.WHITE

## The chance that a hit starts a fire, as AttackAbility.ignites.
@export var ignites: float = 0.0
## What a hit does to a local, or null.
@export var hit: HitEffect = null
## What it does on the spikes of a wall, to whoever strikes them and whoever is right beside them, or
## null.
@export var near: HitEffect = null

@export_group("Look")
## A bolt goes from whoever shoots to where it hits.
@export var arcs: bool = false
## Spikes of ice that shoot out of the ground where it hits, and flakes of snow that fall there.
## These are for a hit on one; a blast has more. Whoever stands beside spikes only gets some flakes.
@export var icicles: int = 0
@export var flakes: int = 0
## How large the cloud is that hangs where it hits, in world units, and for how many seconds.
@export var cloud: float = 0.0
@export var cloud_time: float = 0.0

var _creed: Creed = null
var _grown: Dictionary = {}   # HitEffect -> the same with what the faction adds


func of_hit() -> HitEffect:
	return _now(hit)


func of_near() -> HitEffect:
	return _now(near)


func _now(effect: HitEffect) -> HitEffect:
	if effect == null:
		return null
	if _creed != Progress.creed:   # it is a new one whenever the faction has something else
		_creed = Progress.creed
		_grown.clear()
	if not _grown.has(effect):
		_grown[effect] = effect.grown(_creed)
	return _grown[effect]


## What a hit with it does, in lines for a tooltip or the Handbook.
func lines() -> PackedStringArray:
	var result := PackedStringArray()
	if ignites > 0.0:
		result.append("%d%% chance to set fire to where it hits" % roundi(ignites * 100.0))
	if hit != null:
		result.append_array(describe(of_hit()))
	return result


## The same for one effect. is_near is for the spikes of a wall.
static func describe(effect: HitEffect, is_near: bool = false) -> PackedStringArray:
	var result := PackedStringArray()
	if effect.slows > 0.0:
		result.append("%d%% slower for %s s%s" % [
			roundi(effect.slows * 100.0), _short(effect.slow_time),
			", %d%% of that in heavy armor" % roundi(effect.slows_heavy * 100.0)
			if effect.slows_heavy < 1.0 else ""])
	if effect.stuns > 0.0:
		result.append("%d%% chance%s to stun for %s s" % [
			roundi(effect.stun_chance * 100.0), " per second" if is_near else "",
			_short(effect.stuns)])
		if effect.stuns_heavy < 1.0:
			result.append("Stuns medium armor for %d%% and heavy armor for %d%% of that" % [
				roundi(effect.stuns_medium * 100.0), roundi(effect.stuns_heavy * 100.0)])
	if effect.jumps > 0:
		result.append("Jumps to %d more, for %s damage" % [
			effect.jumps,
			"%d%% of its" % roundi(effect.jump_share * 100.0) if effect.jump_share > 0.0 else
			_short(effect.jump_damage)])
	if effect.poisons > 0.0:
		result.append("%d%% of its damage again, over %s s" % [
			roundi(effect.poisons * 100.0), _short(effect.poison_time)])
	if effect.stings > 0.0:
		result.append("%s damage a second, for %s s" % [
			_short(effect.stings), _short(effect.sting_time)])
	return result


static func _short(number: float) -> String:
	return str(snappedf(number, 0.01)).trim_suffix(".0")
