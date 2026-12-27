## HandbookArticle — one article of the Handbook, written or put together from a data file.
class_name HandbookArticle
extends RefCounted

var title: String = ""
var chapter: String = ""
## The first sentences, also shown when the cursor is on a link to it.
var summary: String = ""
## Headings and what is under them, as [heading, text]. A heading can be empty.
var sections: Array[PackedStringArray] = []
## What the picture shows: a building, unit or enemy. Or null.
var subject: EntityData = null


func add(heading: String, text: String) -> void:
	if text != "":
		sections.append(PackedStringArray([heading, text]))
