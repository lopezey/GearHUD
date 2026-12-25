extends Node2D
# A thin slanted gauge in the game's own flat two-tone style. It empties toward the
# outer edge of the screen; the full end is always the one nearest the clock.

const FRAME = Color("4d5d68")
const EMPTY = Color(0.043, 0.047, 0.063, 0.48)
const INK = Color("0b0c10")
const NOTCH = Color(0.847, 0.827, 0.867, 0.6)
const SECTION = Color(0.043, 0.047, 0.063, 0.62)
const LOST = Color("c4182a")
const STRIVE_BACK = Color(0.05, 0.04, 0.06, 0.82)
const TENSION_BACK = Color(0.17, 0.17, 0.20, 0.62)
const Art = preload("res://GearHUD/Art.gd")

export var size = Vector2(200, 10)
export var lean = 3.0
export var color = Color.yellow
export var highlight = Color.white
export var notch = -1.0
export var from_left = false
export var tension = false  # the super meter, which the Strive look draws its own way

var _value = 1.0
var _lost = 0.0
var _predicted = -1.0
var _frame = FRAME
var _strive = false
var _back = STRIVE_BACK
var _sections = 0


# Strive's own gauge: straight, frameless, shading from `highlight` at the outer edge
# to `color` at the clock.
func set_strive(on: bool) -> void:
	if on != _strive:
		_strive = on
		update()


# `lost` is drawn in red past the value. `predicted` shades what the turn preview
# expects to lose; negative hides it.
func show_values(value: float, lost := 0.0, predicted := -1.0) -> void:
	value = clamp(value, 0.0, 1.0)
	lost = clamp(lost, 0.0, 1.0)
	if value != _value or lost != _lost or predicted != _predicted:
		_value = value
		_lost = lost
		_predicted = predicted
		update()


func set_tones(main: Color, light: Color) -> void:
	if main != color or light != highlight:
		color = main
		highlight = light
		update()


# What shows behind an unfilled Strive gauge.
func set_back(tone := STRIVE_BACK) -> void:
	if tone != _back:
		_back = tone
		update()


func set_frame(tone: Color) -> void:
	if tone != _frame:
		_frame = tone
		update()


# Thin lines that split the gauge into this many equal parts. 0 for none.
func set_sections(count: int) -> void:
	if count != _sections:
		_sections = count
		update()


# Dark over the fill, and light where the gauge is empty so that they still show.
func _draw_sections() -> void:
	for i in range(1, _sections):
		var share = float(i) / _sections
		var x = round(size.x * (share if from_left else 1.0 - share))
		var tone = SECTION if share < max(_value, _lost) else FRAME
		if _strive:
			draw_rect(Rect2(x, 0, 1, size.y), tone)
		else:
			_slab(x, x + 1, 0, size.y, tone)


func _slab(x0: float, x1: float, y0: float, y1: float, tone: Color) -> void:
	if x1 - x0 < 0.5:
		return
	var top = lean * (1.0 - y0 / size.y)
	var bottom = lean * (1.0 - y1 / size.y)
	draw_colored_polygon(PoolVector2Array([Vector2(x0 + top, y0), Vector2(x1 + top, y0), Vector2(x1 + bottom, y1), Vector2(x0 + bottom, y1)]), tone)


# One stretch of the gauge art. Its ends keep their shape however wide the bar is.
func _strip(x0: float, x1: float, left: Color, right: Color) -> void:
	var tex = Art.tex("hud_gauge")
	var tw = float(tex.get_width())
	var half = size.x * 0.5
	for part in [[x0, min(x1, half), 0.0], [max(x0, half), x1, tw - size.x]]:
		if part[1] - part[0] < 0.5:
			continue
		var tones = []
		var uv = []
		for x in [part[0], part[1]]:
			tones.append(left.linear_interpolate(right, x / size.x))
			uv.append((x + part[2]) / tw)
		draw_polygon(PoolVector2Array([Vector2(part[0], 0), Vector2(part[1], 0), Vector2(part[1], size.y), Vector2(part[0], size.y)]),
			PoolColorArray([tones[0], tones[1], tones[1], tones[0]]),
			PoolVector2Array([Vector2(uv[0], 0), Vector2(uv[1], 0), Vector2(uv[1], 1), Vector2(uv[0], 1)]), tex)


# From one share of the bar to another, counted from its full end.
func _share(from: float, to: float, left: Color, right: Color) -> void:
	var w = size.x
	if from_left:
		_strip(round(w * from), round(w * to), left, right)
	else:
		_strip(round(w * (1.0 - to)), round(w * (1.0 - from)), left, right)


# The super meter, as Strive's Tension gauge: a see-through strip with no frame. Strive's
# line at the half is left out: a level is spent whole here, and its number is beside it.
func _draw_tension() -> void:
	_strip(0.0, size.x, TENSION_BACK, TENSION_BACK)
	_share(0.0, _value, highlight, color)


func _draw_strive() -> void:
	if tension:
		_draw_tension()
		return
	# The gauge art has its corner pixels cut, so what is behind it steps round them too.
	var w = size.x
	var h = size.y
	for row in [Rect2(1, -1, w - 2, 1), Rect2(0, 0, w, 1), Rect2(-1, 1, w + 2, h - 2), Rect2(0, h - 1, w, 1), Rect2(1, h, w - 2, 1)]:
		draw_rect(row, _back)
	if _frame != FRAME:  # a warning: low health
		for side in [Rect2(1, -1, w - 2, 1), Rect2(1, h, w - 2, 1), Rect2(-1, 1, 1, h - 2), Rect2(w, 1, 1, h - 2),
				Rect2(0, 0, 1, 1), Rect2(w - 1, 0, 1, 1), Rect2(0, h - 1, 1, 1), Rect2(w - 1, h - 1, 1, 1)]:
			draw_rect(side, _frame)
	if _lost > _value:
		_share(_value, _lost, LOST, LOST)
	_share(0.0, _value, highlight, color)
	if _predicted >= 0.0 and _predicted < _value:
		var tone = Color(0.77, 0.09, 0.16, 0.6)
		_share(_predicted, _value, tone, tone)
	_draw_sections()
	if notch > 0.0 and notch < 1.0 and _value < 1.0:  # the big BURST covers it when full
		var nx = round(size.x * (notch if from_left else 1.0 - notch))
		draw_rect(Rect2(nx, -1, 1, size.y + 2), NOTCH)


func _draw() -> void:
	if _strive:
		_draw_strive()
		return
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
		_draw_sections()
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
	_draw_sections()
	if notch > 0.0 and notch < 1.0:
		var nx = round(w * (1.0 - notch))
		_slab(nx - 1, nx + 2, -1, h + 1, INK)
		_slab(nx, nx + 1, -2, h + 2, _frame)
