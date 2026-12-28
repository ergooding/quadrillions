## ActionPage — a button of a building that opens a page with more buttons.
class_name ActionPage
extends EntityData

@export var entries: Array[EntityData] = []


static func create(
		p_id: String, title: String, key: String, text: String, p_entries: Array) -> ActionPage:
	var result := ActionPage.new()
	result.id = p_id
	result.display_name = title
	result.hotkey = key
	result.description = text
	result.entries.assign(p_entries)
	return result
