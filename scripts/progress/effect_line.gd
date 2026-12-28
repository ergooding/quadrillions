## EffectLine — one thing that a decree or doctrine gives or takes, in words.
class_name EffectLine
extends RefCounted

var text: String = ""
## False for what it takes.
var is_gain: bool = true


func _init(p_text: String, p_is_gain: bool) -> void:
	text = p_text
	is_gain = p_is_gain


func color() -> Color:
	return UiArt.GREEN if is_gain else UiArt.RED


static func gains_first(lines: Array[EffectLine]) -> Array[EffectLine]:
	var result := lines.filter(func(line: EffectLine) -> bool: return line.is_gain)
	result.append_array(lines.filter(func(line: EffectLine) -> bool: return not line.is_gain))
	return result


## All of them in one sentence, without the period.
static func describe_all(lines: Array[EffectLine]) -> String:
	var text := ", ".join(lines.map(func(line: EffectLine) -> String: return line.text))
	return text.left(1).to_upper() + text.substr(1)
