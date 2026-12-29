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
## The step of a policy, or 0 while it isn't in force.
var _step: int = 0
var _shown_step: int = -1
var _lines: Array[Label] = []


static func create(p_decree: DecreeData, card_size: Vector2) -> DecreeCard:
	var result := DecreeCard.new()
	result.decree = p_decree
	result.size = card_size
	return result


func _init() -> void:
	# With focus, Space would press it.
	focus_mode = Control.FOCUS_NONE
	texture_filter = UiArt.FILTER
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
	var y := _write_effects(1)
	if not decree.cost.is_empty():
		var price := PriceRow.new()
		price.position = Vector2(PAD + 2.0, y + 4.0)
		price.show_price(Price.create(decree.cost))
		add_child(price)
		y += 4.0 + price.size.y
	if y > size.y - STRIP:
		push_warning("decree_card.gd: %s does too much for its card" % decree.display_name)


## What it gives and takes at a step. Returns where that ends.
func _write_effects(step: int) -> float:
	_shown_step = step
	for line: Label in _lines:
		line.queue_free()
	_lines.clear()
	var y := PAD + HEAD
	for effect: EffectLine in decree.effects(step):
		y += _add_line(effect.text, effect.color(), y)
	return y


## Returns the height it takes.
func _add_line(text: String, color: Color, y: float) -> float:
	var label := UiArt.label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(PAD + 2.0, y)
	label.size.x = size.x - PAD * 2.0 - 4.0
	add_child(label)
	_lines.append(label)
	return label.get_minimum_size().y


## Say how things stand, in a few words. The step is what a policy is at or would start at.
func show_state(state: Government.State, status: String, step: int) -> void:
	_state = state
	_status = status
	_step = step if state == Government.State.IN_FORCE else 0
	# Only policies have steps, and they cost nothing, so no price has to move.
	if step != _shown_step:
		_write_effects(step)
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
	var rect := Rect2(Vector2.ZERO, size)
	var in_force := _state == Government.State.IN_FORCE
	draw_rect(rect, UiArt.OUTLINE)
	UiArt.draw_stone(self, rect.grow(-1.0))
	draw_rect(rect.grow(-5.0), Color(UiArt.SCREEN, 0.82))
	if is_hovered():
		draw_rect(rect.grow(-1.0), Color(1.0, 1.0, 1.0, 0.07))
	UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.METAL_LIGHT, UiArt.METAL_DARK)
	if in_force:
		UiArt.draw_bevel(self, rect.grow(-1.0), UiArt.GOLD, UiArt.GOLD, 3.0)

	var tint := Color.WHITE if _is_open() else Color(0.42, 0.42, 0.46)
	draw_texture(UiArt.icon(decree.id, decree.color), Vector2(PAD, PAD), tint)
	if decree.is_policy:
		for i: int in range(decree.most_steps):
			var lamp := Rect2(PAD + 60.0 + i * 18.0, PAD + LINE + 6.0, 14.0, 8.0)
			draw_rect(lamp, UiArt.OUTLINE)
			draw_rect(lamp.grow(-2.0), UiArt.GOLD if i < _step else UiArt.METAL_DARK)
	var font := UiArt.font(2)
	draw_string(
		font, Vector2(0.0, PAD + 17.0), "[%s]" % decree.hotkey, HORIZONTAL_ALIGNMENT_RIGHT,
		size.x - PAD, font.fixed_size, UiArt.GOLD
	)
	var color := _status_color()
	var strip := Rect2(6.0, size.y - STRIP - 6.0, size.x - 12.0, STRIP)
	draw_rect(strip, Color(color, 0.22))
	draw_string(
		font, strip.position + Vector2(PAD, 18.0), _status, HORIZONTAL_ALIGNMENT_LEFT, -1,
		font.fixed_size, color
	)
