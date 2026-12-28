## HandbookPage — resource with a written article of the Handbook, about something that isn't
## a building, unit or other type with a data file. Those get theirs from their data.
class_name HandbookPage
extends Resource

@export var title: String = ""

## Place among the written articles, from low to high.
@export var order: int = 0

## Other words that link to it, exactly as they are written, such as "waves".
@export var words: PackedStringArray = []

## Paragraphs, with an empty line in between. Lines that start with "- " make a list. The
## names of other articles become links by themselves. Leave out numbers that are in data
## files, because they would go out of date here.
@export_multiline var text: String = ""
