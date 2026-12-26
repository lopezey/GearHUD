extends Node2D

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
export var tension = false

var _value = 1.0
var _lost = 0.0
var _predicted = -1.0
var _frame = FRAME
var _strive = false
var _back = STRIVE_BACK
var _sections = 0
var _over = 0.0
var _over_was = 0.0
var _over_after = -1.0
var _over_tones = []


func set_strive(on: bool) -> void:
	if on != _strive:
		_strive = on
		update()


func show_values(value: float, lost := 0.0, predicted := -1.0) -> void:
	value = clamp(value, 0.0, 1.0)
	lost = clamp(lost, 0.0, 1.0)
	if value != _value or lost != _lost or predicted != _predicted:
		_value = value
		_lost = lost
		_predicted = predicted
		update()


func show_over(value := 0.0, was := 0.0, after := -1.0, tones := []) -> void:
	if value != _over or was != _over_was or after != _over_after or tones != _over_tones:
		_over = value
		_over_was = was
		_over_after = after
		_over_tones = tones
		update()


func _draw_over() -> void:
	if _over <= 0.0:
		return
	_over_part(_over, max(_over, _over_was), LOST, LOST)
	_over_part(0.0, _over, _over_tones[0], _over_tones[1])
	if _over_after >= 0.0 and _over_after < _over:
		var tone = Color(0.77, 0.09, 0.16, 0.6)
		_over_part(_over_after, _over, tone, tone)
	if _over < 1.0:
		_over_part(_over, _over + 1.0 / size.x, INK, INK)


func _over_part(from: float, to: float, main: Color, light: Color) -> void:
	if _strive:
		_share(from, to, light, main)
		return
	var a = round(size.x * (from if from_left else 1.0 - to))
	var b = round(size.x * (to if from_left else 1.0 - from))
	_slab(a, b, 0, size.y, main)
	if main != light:
		_slab(a, b, 1, 3, light)


func set_tones(main: Color, light: Color) -> void:
	if main != color or light != highlight:
		color = main
		highlight = light
		update()


func set_back(tone := STRIVE_BACK) -> void:
	if tone != _back:
		_back = tone
		update()


func set_frame(tone: Color) -> void:
	if tone != _frame:
		_frame = tone
		update()


func set_sections(count: int) -> void:
	if count != _sections:
		_sections = count
		update()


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


func _share(from: float, to: float, left: Color, right: Color) -> void:
	var w = size.x
	if from_left:
		_strip(round(w * from), round(w * to), left, right)
	else:
		_strip(round(w * (1.0 - to)), round(w * (1.0 - from)), left, right)


func _draw_tension() -> void:
	_strip(0.0, size.x, TENSION_BACK, TENSION_BACK)
	_share(0.0, _value, highlight, color)


func _draw_strive() -> void:
	if tension:
		_draw_tension()
		return
	var w = size.x
	var h = size.y
	for row in [Rect2(1, -1, w - 2, 1), Rect2(0, 0, w, 1), Rect2(-1, 1, w + 2, h - 2), Rect2(0, h - 1, w, 1), Rect2(1, h, w - 2, 1)]:
		draw_rect(row, _back)
	if _frame != FRAME:
		for side in [Rect2(1, -1, w - 2, 1), Rect2(1, h, w - 2, 1), Rect2(-1, 1, 1, h - 2), Rect2(w, 1, 1, h - 2),
				Rect2(0, 0, 1, 1), Rect2(w - 1, 0, 1, 1), Rect2(0, h - 1, 1, 1), Rect2(w - 1, h - 1, 1, 1)]:
			draw_rect(side, _frame)
	if _lost > _value:
		_share(_value, _lost, LOST, LOST)
	_share(0.0, _value, highlight, color)
	if _predicted >= 0.0 and _predicted < _value:
		var tone = Color(0.77, 0.09, 0.16, 0.6)
		_share(_predicted, _value, tone, tone)
	_draw_over()
	_draw_sections()
	if notch > 0.0 and notch < 1.0 and _value < 1.0:
		var nx = round(size.x * (notch if from_left else 1.0 - notch))
		draw_rect(Rect2(nx, -1, 1, size.y + 2), NOTCH)


func _draw() -> void:
	if _strive:
		_draw_strive()
		return
	var w = size.x
	var h = size.y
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
		_draw_over()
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
	_draw_over()
	_draw_sections()
	if notch > 0.0 and notch < 1.0:
		var nx = round(w * (1.0 - notch))
		_slab(nx - 1, nx + 2, -1, h + 1, INK)
		_slab(nx, nx + 1, -2, h + 2, _frame)
