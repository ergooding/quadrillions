## DecreeCard — a policy or order in the GovernmentWindow: what it gives and takes, what it
## costs, and how things stand with it. The whole card is the button.
class_name DecreeCard
extends BaseButton

const PAD: float = 10.0
const LINE: float = 20.0
const HEAD: float = 48.0
const STRIP: float = 24.0

var decree: DecreeData = null

var _state: Government.State = Government.State.AVAILABLE
var _status: String = ""
var _lines: Array[Label] = []


static func create(p_decree: DecreeData, card_size: Vector2) -> DecreeCard:
	var result := DecreeCard.new()
	result.decree = p_decree
	result.size = card_size
	return result


func _init() -> void:
	# With focus, Space would press it.
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _ready() -> void:
	var title := HandbookLink.create(decree.display_name)
	title.position = Vector2(PAD + 60.0, PAD)
	add_child(title)
	if not decree.is_policy:
		var pace := UiArt.label("every %d s" % int(decree.cooldown), UiArt.TEXT_DIM)
		pace.position = Vector2(PAD + 60.0, PAD + LINE)
		add_child(pace)
	var y := PAD + HEAD
	for effect: EffectLine in decree.effects():
		y += _add_line(effect.text, effect.color(), y)
	if not decree.cost.is_empty():
		y += _add_line("costs %s" % Economy.describe(decree.cost), UiArt.YELLOW, y)
	if y > size.y - STRIP:
		push_warning("decree_card.gd: %s does too much for its card" % decree.display_name)


## Returns the height it takes.
func _add_line(text: String, color: Color, y: float) -> float:
	var label := UiArt.label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(PAD + 2.0, y)
	label.size.x = size.x - PAD * 2.0 - 4.0
	add_child(label)
	_lines.append(label)
	return label.get_minimum_size().y


## Say how things stand, in a few words.
func show_state(state: Government.State, status: String) -> void:
	_state = state
	_status = status
	# What can't be had now steps back, but stays readable.
	for line: Label in _lines:
		line.modulate = Color(1.0, 1.0, 1.0, 1.0 if _is_open() else 0.6)
	queue_redraw()


func _is_open() -> bool:
	return _state == Government.State.IN_FORCE or _state == Government.State.AVAILABLE


func _status_color() -> Color:
	match _state:
		Government.State.IN_FORCE:
			return UiArt.GOLD
		Government.State.AVAILABLE:
			return UiArt.GREEN
		Government.State.TOO_EXPENSIVE, Government.State.NO_SUPPLIES:
			return UiArt.RED
	return UiArt.TEXT_DIM


func _draw() -> void:
	var p := float(UiArt.PIXEL)
	var rect := Rect2(Vector2.ZERO, size)
	var in_force := _state == Government.State.IN_FORCE
	draw_rect(rect, UiArt.OUTLINE)
	draw_texture_rect(UiArt.metal(), rect.grow(-p), true)
	draw_rect(rect.grow(-p * 3.0), Color(UiArt.SCREEN, 0.82))
	if is_hovered():
		draw_rect(rect.grow(-p), Color(1.0, 1.0, 1.0, 0.07))
	UiArt.draw_bevel(self, rect.grow(-p), UiArt.METAL_LIGHT, UiArt.METAL_DARK)
	if in_force:
		for width: float in [p, p * 2.0]:
			UiArt.draw_bevel(self, rect.grow(-width), UiArt.GOLD, UiArt.GOLD)

	var tint := Color.WHITE if _is_open() else Color(0.42, 0.42, 0.46)
	draw_texture(UiArt.icon(decree.id, decree.color), Vector2(PAD, PAD), tint)
	var font := UiArt.font(2)
	draw_string(
		font, Vector2(0.0, PAD + 17.0), "[%s]" % decree.hotkey, HORIZONTAL_ALIGNMENT_RIGHT,
		size.x - PAD, font.fixed_size, UiArt.GOLD
	)
	var color := _status_color()
	var strip := Rect2(p * 3.0, size.y - STRIP - p * 3.0, size.x - p * 6.0, STRIP)
	draw_rect(strip, Color(color, 0.22))
	draw_string(
		font, strip.position + Vector2(PAD, 18.0), _status, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font.fixed_size, color
	)
