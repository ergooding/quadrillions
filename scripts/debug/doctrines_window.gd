## DoctrinesWindow — every doctrine of the campaign with what it does and a box to tick, for debug
## mode. DebugMode opens it and switches them.
class_name DoctrinesWindow
extends ModalWindow

## The player ticked something, and these are the doctrines from now on.
signal switched(doctrines: Array[FactionAsset])

const WINDOW_SIZE := Vector2(760.0, 660.0)
const NAME_HEIGHT: float = 30.0

# Set before it is added.
var doctrines: Array[FactionAsset] = []
var active: Array[FactionAsset] = []

var _checks: Dictionary = {}   # FactionAsset -> ConsoleCheck


func _ready() -> void:
	# Below the Handbook, which can open over it.
	layer = 40
	make_plate(WINDOW_SIZE, "Doctrines")
	plate.screens = [Rect2(EDGE, HEAD_HEIGHT, -EDGE, -EDGE)]
	add_right_button("All off", 106.0, _turn_all_off)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = EDGE + 12.0
	scroll.offset_right = -EDGE - 8.0
	scroll.offset_top = HEAD_HEIGHT + 8.0
	scroll.offset_bottom = -EDGE - 8.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	plate.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	for school: int in range(FactionAsset.SCHOOL_NAMES.size()):
		var of_school := doctrines.filter(
			func(doctrine: FactionAsset) -> bool: return doctrine.school == school)
		if of_school.is_empty():
			continue
		if FactionAsset.SCHOOL_NAMES[school] != "":
			list.add_child(UiArt.label(FactionAsset.SCHOOL_NAMES[school], UiArt.INK, 2.0))
		for doctrine: FactionAsset in of_school:
			_add_row(list, doctrine)


func _add_row(list: VBoxContainer, doctrine: FactionAsset) -> void:
	var check := ConsoleCheck.new()
	check.text = doctrine.display_name
	check.is_ticked = doctrine in active
	check.custom_minimum_size.y = NAME_HEIGHT
	# After the box has changed.
	check.pressed.connect(_tell)
	list.add_child(check)
	_checks[doctrine] = check
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", int(ConsoleCheck.BOX) + 12)
	room.add_theme_constant_override("margin_right", 12)
	room.add_theme_constant_override("margin_bottom", 10)
	var rule := UiArt.label(doctrine.rule_text(), UiArt.TEXT_DIM)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room.add_child(rule)
	list.add_child(room)


func _turn_all_off() -> void:
	for check: ConsoleCheck in _checks.values():
		check.is_ticked = false
	_tell()


func _tell() -> void:
	var result: Array[FactionAsset] = []
	for doctrine: FactionAsset in _checks:
		if (_checks[doctrine] as ConsoleCheck).is_ticked:
			result.append(doctrine)
	switched.emit(result)


## Every key belongs to the window while it is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		close()
