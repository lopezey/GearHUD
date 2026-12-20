extends Node2D
# A thin slanted gauge in the game's own flat two-tone style. It empties toward the
# outer edge of the screen; the full end is always the one nearest the clock.

const FRAME = Color("4d5d68")
const EMPTY = Color(0.043, 0.047, 0.063, 0.48)
const INK = Color("0b0c10")
const LOST = Color("c4182a")

export var size = Vector2(200, 10)
export var lean = 3.0
export var color = Color.yellow
export var highlight = Color.white
export var notch = -1.0
export var from_left = false
export var segments = 0

var _value = 1.0
var _lost = 0.0
var _predicted = -1.0
var _frame = FRAME


# `lost` is drawn in red past the value. `predicted` shades what the turn preview
# expects to lose; negative hides it.
func show_values(value: float, lost := 0.0, predicted := -1.0) -> void:
	value = clamp(value, 0.0, 1.0)
	if value != _value or lost != _lost or predicted != _predicted:
		_value = value
		_lost = clamp(lost, 0.0, 1.0)
		_predicted = predicted
		update()


func set_tones(main: Color, light: Color) -> void:
	if main != color or light != highlight:
		color = main
		highlight = light
		update()


func set_frame(tone: Color) -> void:
	if tone != _frame:
		_frame = tone
		update()


func _slab(x0: float, x1: float, y0: float, y1: float, tone: Color) -> void:
	if x1 - x0 < 0.5:
		return
	var top = lean * (1.0 - y0 / size.y)
	var bottom = lean * (1.0 - y1 / size.y)
	draw_colored_polygon(PoolVector2Array([Vector2(x0 + top, y0), Vector2(x1 + top, y0), Vector2(x1 + bottom, y1), Vector2(x0 + bottom, y1)]), tone)


func _draw() -> void:
	var w = size.x
	var h = size.y
	# Hollow 1px perimeter frame so the translucent EMPTY track lets the stage show through
	_slab(-2, w + 2, -2, -1, _frame)
	_slab(-2, w + 2, h + 1, h + 2, _frame)
	_slab(-2, -1, -1, h + 1, _frame)
	_slab(w + 1, w + 2, -1, h + 1, _frame)
	_slab(-1, w + 1, -1, h + 1, EMPTY)
	var fill_c = Color(color.r, color.g, color.b, color.a * 0.94)
	var hi_c = Color(highlight.r, highlight.g, highlight.b, highlight.a * 0.94)
	if from_left:
		var x = round(w * _value)
		if _lost > _value:
			_slab(x, round(w * _lost), 0, h, LOST)
		_slab(0, x, 0, h, fill_c)
		_slab(0, x, 1, 3, hi_c)
		if _predicted >= 0.0 and _predicted < _value:
			_slab(round(w * _predicted), x, 0, h, Color(0.77, 0.09, 0.16, 0.6))
		if segments > 1:
			for s in range(1, segments):
				var sx = round(w * float(s) / float(segments))
				_slab(sx, sx + 1, 0, h, INK)
		if notch > 0.0 and notch < 1.0:
			var nx = round(w * notch)
			_slab(nx - 1, nx + 2, -1, h + 1, INK)
			_slab(nx, nx + 1, -2, h + 2, _frame)
		return
	var x = round(w * (1.0 - _value))
	if _lost > _value:
		_slab(round(w * (1.0 - _lost)), x, 0, h, LOST)
	_slab(x, w, 0, h, fill_c)
	_slab(x, w, 1, 3, hi_c)
	if _predicted >= 0.0 and _predicted < _value:
		_slab(x, round(w * (1.0 - _predicted)), 0, h, Color(0.77, 0.09, 0.16, 0.6))
	if segments > 1:
		for s in range(1, segments):
			var sx = round(w * float(s) / float(segments))
			_slab(sx, sx + 1, 0, h, INK)
	if notch > 0.0 and notch < 1.0:
		var nx = round(w * (1.0 - notch))
		_slab(nx - 1, nx + 2, -1, h + 1, INK)
		_slab(nx, nx + 1, -2, h + 2, _frame)
