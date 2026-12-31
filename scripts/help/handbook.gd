## Handbook — everything the game explains, as articles that link to each other. Every type
## with a data file gets an article made from that data, so that it can't go out of date.
## The rest is written, in resources/handbook/. HandbookWindow shows them.
##
## Links make themselves: wherever a text names another article, that name is a link.
class_name Handbook
extends RefCounted

const START: String = "First steps"
const HOW_TO_PLAY: String = "How to play"

## Folders with a data file for each type, and the chapter they make. In the order of the
## table of contents, after the written articles.
const FOLDERS: Array[Array] = [
	["building_data", "Buildings"], ["unit_data", "Units"], ["civilizations", "Civilizations"],
	["enemy_data", "Locals"], ["native_buildings", "Local buildings"],
	["native_groups", "Territories"],
	["tech_data", "Technologies"], ["decree_data", "Decrees"], ["mission_data", "Missions"],
	["world_types", "Worlds"], ["infrastructure", "Infrastructure"], ["doctrines", "Doctrines"],
	["modifiers", "Small modifiers"],
]

static var _articles: Dictionary = {}   # title -> HandbookArticle
static var _words: Dictionary = {}      # word -> title
static var _finder: RegEx = null


## Write everything again when it is asked for next, because the numbers of something changed.
static func forget() -> void:
	_articles.clear()
	_words.clear()


static func article(title: String) -> HandbookArticle:
	_load()
	return _articles.get(title)


static func chapters() -> PackedStringArray:
	var result := PackedStringArray([HOW_TO_PLAY])
	for folder: Array in FOLDERS:
		result.append(folder[1])
	return result


static func in_chapter(chapter: String) -> Array[HandbookArticle]:
	_load()
	var result: Array[HandbookArticle] = []
	for each: HandbookArticle in _articles.values():
		if each.chapter == chapter:
			result.append(each)
	return result


## The title of the first article that a text names, or "".
static func named_in(text: String) -> String:
	_load()
	var found := _finder.search(text)
	return _words[found.get_string(1)] if found != null else ""


## The text for a RichTextLabel, with every other article it names as a link. Each is only
## linked once. linked keeps count, for texts that belong together.
static func with_links(text: String, own_title: String, linked: Dictionary = {}) -> String:
	_load()
	var result := ""
	var at := 0
	for found: RegExMatch in _finder.search_all(text):
		var title: String = _words[found.get_string(1)]
		result += _plain(text.substr(at, found.get_start() - at))
		at = found.get_end()
		if title == own_title or linked.has(title):
			result += _plain(found.get_string())
		else:
			linked[title] = true
			result += "[url=%s]%s[/url]" % [title, _plain(found.get_string())]
	return result + _plain(text.substr(at))


static func _plain(text: String) -> String:
	return text.replace("[", "[lb]")


# ---------------------------------------------------------------------------
# Putting it together
# ---------------------------------------------------------------------------

static func _load() -> void:
	if not _articles.is_empty():
		return
	CombatTables.ensure()
	var pages: Array = files("handbook")
	pages.sort_custom(func(a: HandbookPage, b: HandbookPage) -> bool: return a.order < b.order)
	for page: HandbookPage in pages:
		var written := HandbookArticle.new()
		written.title = page.title
		written.chapter = HOW_TO_PLAY
		var parts := page.text.strip_edges().split("\n\n", true, 1)
		written.summary = parts[0]
		if parts.size() > 1:
			written.add("", parts[1])
		_articles[page.title] = written
		for word: String in page.words:
			_words[word] = page.title
	var types: Dictionary = {}   # folder -> Array of what is in it
	for folder: Array in FOLDERS:
		types[folder[0]] = files(folder[0])
	for folder: Array in FOLDERS:
		for data: Resource in types[folder[0]]:
			if data is MissionData and (data as MissionData).is_retired:
				continue
			if data is UnitData and (data as UnitData).is_retired:
				continue
			if data is TechTree:
				continue
			var made := HandbookTexts.create(data, types)
			made.chapter = folder[1]
			_articles[made.title] = made
	_make_finder()


## Everything in a folder of data files, sorted by file name.
static func files(folder: String) -> Array:
	var path := "res://resources/%s/" % folder
	var result := []
	for file: String in DirAccess.get_files_at(path):
		# An exported game has a .remap for every file.
		var file_name := file.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			result.append(load(path + file_name))
	return result


## Longer names come first, so that "Gun Tower" is not taken for "Tower".
static func _make_finder() -> void:
	for title: String in _articles:
		_words[title] = title
	var words := _words.keys()
	words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	_finder = RegEx.create_from_string("\\b(%s)(?:s|es)?\\b" % "|".join(words))
