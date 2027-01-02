## Tip — what a tooltip says: a name with its key, what is in the way, a price, rows of facts
## and at most one short sentence. TipSlip draws it, and Facts makes the rows of a type.
class_name Tip
extends RefCounted

## One icon with a word or number behind it. Either can be missing.
class Fact:
	var icon: String = ""
	var text: String = ""
	var color: Color = UiArt.TEXT
	## In smaller letters, for what matters less.
	var is_small: bool = false

	func _init(p_icon: String, p_text: String, p_color: Color = UiArt.TEXT) -> void:
		icon = p_icon
		text = p_text
		color = p_color


## The Handbook looks for a name in here. Without a title nothing shows.
var title: String = ""
## Such as "[X]", or "".
var key: String = ""
var price: Price = null
## Each is an Array of Fact, side by side.
var rows: Array[Array] = []
## For what neither a number nor an icon can say.
var text: String = ""


static func create(p_title: String, p_key: String = "", p_text: String = "") -> Tip:
	var result := Tip.new()
	result.title = p_title
	result.key = p_key
	result.text = p_text
	return result


## A row with a single fact.
func add(icon: String, words: String, color: Color = UiArt.TEXT) -> Tip:
	rows.append([Fact.new(icon, words, color)])
	return self


func add_row(facts: Array) -> Tip:
	if not facts.is_empty():
		rows.append(facts)
	return self


## Changes such as "+20% damage, -5% speed", a row each: green for a gain and red for a loss.
func add_changes(changes: String) -> Tip:
	for change: String in changes.split(", ", false):
		add("", change.left(1).to_upper() + change.substr(1),
			UiArt.GREEN if change.begins_with("+") else UiArt.RED if change.begins_with("-")
			else UiArt.TEXT)
	return self


## What stands in the way.
func add_problem(problem: String) -> Tip:
	return add("lock", problem, UiArt.RED) if problem != "" else self


func add_refund() -> Tip:
	return add("", "Full refund", UiArt.GREEN)


## Changes whenever it says something else. PriceRow sees by itself what the player can afford.
func signature() -> String:
	var parts := PackedStringArray([title, key, text])
	if price != null:
		parts.append(str([price.cost, price.population, price.intelligence, price.time, price.upkeep]))
	for row: Array in rows:
		parts.append("-")
		for fact: Fact in row:
			parts.append(str([fact.icon, fact.text, fact.color, fact.is_small]))
	return "|".join(parts)
