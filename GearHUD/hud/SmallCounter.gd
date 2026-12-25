extends Node2D
# The small COUNTER for lighter hits: gold letters with an oversized C, under the health
# bar of whoever landed the hit. It lands with a flash and stays up over the combo
# number, as in Strive. Big hits get the full-screen word in CounterMoment.gd.

const GOLD = Color("f2b52c")
const STRIVE_GOLD = Color("ffc541")
const TOP = 45.0
const EDGE = 14.0
const HOLD = 1.2
const SLAM = 1.7
const Art = preload("res://GearHUD/Art.gd")

var flip = false
var drop = 0.0  # lower, to clear bars that reach further down
var _tween: SceneTreeTween
var _letters = []
var _bottom = 0.0
var _brush = Sprite.new()
var _wide = 0.0
var _strive = false
var _art = false


func _init() -> void:
	visible = false
	z_index = 11  # over the combo number and other pop-ups
	_brush.visible = false
	add_child(_brush)
	for text in ["C", "OUNTER"]:
		var label = Label.new()
		label.text = text
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_letters.append(label)


func set_strive(on: bool) -> void:
	_strive = on
	_lay_out()


# In the Strive look: a thin brown edge, letters set close, and paint behind their feet.
func set_art(on: bool) -> void:
	_art = on
	_brush.visible = on
	_lay_out()


func _lay_out() -> void:
	var on = _strive
	var edge = 1 if _art else 3
	var rim = Art.RIM if _art else Color("07080a")
	var fonts = [Art.font(on, 60 if on else 45, edge, rim), Art.font(on, (36 if _art else 32) if on else 27, edge, rim)]
	var widths = []
	for i in range(2):
		_letters[i].add_font_override("font", fonts[i])
		widths.append(fonts[i].get_string_size(_letters[i].text).x)
	if _art:
		widths[0] -= 3
	var x = 640.0 - EDGE - widths[0] - widths[1] if flip else EDGE
	_letters[0].rect_position = Vector2(round(x), TOP)
	# Both sizes stand on the same line.
	_letters[1].rect_position = Vector2(round(x + widths[0]), round(TOP + fonts[0].get_ascent() - fonts[1].get_ascent()))
	_bottom = TOP + fonts[0].get_height()
	_wide = widths[0] + widths[1]
	if _art:
		Art.banner(_brush, "counter", _letters[0].rect_position.x, _wide, 6, TOP + fonts[0].get_ascent(), flip)


func bottom_y() -> float:
	return _bottom + drop if visible else 0.0


func play(strength := 1.0) -> void:
	stop()
	var gold = STRIVE_GOLD if _art else GOLD
	for label in _letters:
		label.add_color_override("font_color", Color(gold.r * strength, gold.g * strength, gold.b * strength))
	visible = true
	_slam(SLAM)
	modulate = Color(3, 3, 3)
	_tween = create_tween()
	_tween.tween_method(self, "_slam", SLAM, 1.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate", Color.white, 0.14)
	_tween.tween_interval(HOLD)
	_fade_out()


# Grows out of the corner by the screen's edge.
func _slam(size: float) -> void:
	scale = Vector2.ONE * size
	var corner = Vector2(640.0 - EDGE if flip else EDGE, TOP)
	position = corner * (1.0 - size) + Vector2(0, drop)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func _fade_out() -> void:
	_tween.tween_property(self, "modulate:a", 0.0, 0.12)
	_tween.tween_callback(self, "stop")
