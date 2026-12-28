## SaveLinks — gives everything that stands or walks on the map a number while a run is saved
## or loaded, so that a saved game can say who fights whom. Buildings, the player's units and
## the natives share the numbers.
##
## It also has the few things that every system needs to save itself: picking plain values
## from an object, and writing down data files by their path.
class_name SaveLinks
extends RefCounted

## The number of nobody, or of something that is gone.
const NONE: int = -1
## Data files are only ever loaded from here, whatever a saved game says.
const DATA_FOLDER: String = "res://resources/"

var _things: Dictionary = {}    # number -> what has it
var _numbers: Dictionary = {}   # instance id -> number


# ---------------------------------------------------------------------------
# Numbers
# ---------------------------------------------------------------------------

## Give something the next number, while saving. Returns it.
func add(thing: Object) -> int:
	var number := _things.size()
	set_number(thing, number)
	return number


## Say what a number stood for, while loading.
func set_number(thing: Object, number: int) -> void:
	_things[number] = thing
	_numbers[thing.get_instance_id()] = number


## The number of something, or NONE. It may be null, dead or freed.
func number_of(thing: Variant) -> int:
	return number_of_id(thing.get_instance_id()) if is_instance_valid(thing) else NONE


## The same for those who only remember an instance id.
func number_of_id(id: int) -> int:
	return _numbers.get(id, NONE)


## What has a number, or null.
func thing(number: int) -> Object:
	return _things.get(number)


func id_of(number: int) -> int:
	return _things[number].get_instance_id() if _things.has(number) else 0


func building(number: int) -> Node3D:
	return thing(number) as Node3D


func unit(number: int) -> PlayerUnit:
	return thing(number) as PlayerUnit


func native(number: int) -> HordeUnit:
	return thing(number) as HordeUnit


## A dictionary that has things as its keys, with their numbers instead. What is gone is left out.
func numbered(by_thing: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key: Variant in by_thing:
		if number_of(key) != NONE:
			result[number_of(key)] = by_thing[key]
	return result


## The other way around.
func with_things(by_number: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for number: int in by_number:
		if thing(number) != null:
			result[thing(number)] = by_number[number]
	return result


# ---------------------------------------------------------------------------
# What several units share, such as the camp they dug in at
# ---------------------------------------------------------------------------

## Everything that was asked for, in the order of its place.
var shared: Array[Object] = []


## The place of something in shared, where it is put if it isn't there yet. NONE for null.
func place_of_shared(what: Object) -> int:
	if what == null:
		return NONE
	if what not in shared:
		shared.append(what)
	return shared.find(what)


func shared_at(place: int) -> Object:
	return null if place == NONE else shared[place]


# ---------------------------------------------------------------------------
# Plain values
# ---------------------------------------------------------------------------

## The named properties of an object. They must be plain values, such as numbers and vectors.
static func pick(from: Object, names: Array[StringName]) -> Dictionary:
	var result: Dictionary = {}
	for name: StringName in names:
		result[name] = from.get(name)
	return result


## Give an object the named properties back. It keeps what it has where an older saved game
## doesn't know one.
static func put(to: Object, names: Array[StringName], saved: Dictionary) -> void:
	for name: StringName in names:
		if saved.has(name):
			to.set(name, saved[name])


# ---------------------------------------------------------------------------
# Data files
# ---------------------------------------------------------------------------

## How a saved game names a data file. Null is "".
static func path_of(data: Resource) -> String:
	if data == null:
		return ""
	if not data.resource_path.begins_with(DATA_FOLDER) or data.resource_path.contains("::"):
		push_error("SaveLinks: %s can't be saved, because it isn't a data file" % data)
		return ""
	return data.resource_path


static func paths_of(all: Array) -> Array[String]:
	var result: Array[String] = []
	for data: Resource in all:
		result.append(path_of(data))
	return result


## The data file with a path, or null for "" and for one that is gone.
static func data_at(path: String) -> Resource:
	if path == "" or not can_load(path):
		return null
	return load(path)


static func all_at(paths: Array) -> Array[Resource]:
	var result: Array[Resource] = []
	for path: String in paths:
		result.append(data_at(path))
	return result


static func can_load(path: String) -> bool:
	return (
		path.begins_with(DATA_FOLDER) and not path.contains("..") and ResourceLoader.exists(path))
