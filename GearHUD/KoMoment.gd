extends Node2D
# Guilty Gear Strive-style KO moment (SLASH! / PERFECT / TIME'S UP / DOUBLE K.O.)
# with a slashed crimson winner banner. Sits on the stage floor behind the fighters,
# matching CounterMoment's look and cut shader.

export var slam_time = 0.08
export var cut_at = 0.18
export var start_scale = 1.45
export var cut_width = 3.5

const SCREEN_CENTER = 320.0
const LOWEST = 262.0
const HIGHEST = 190.0
const BANNER_TOP = 228.0
const BANNER_MARGIN = 20.0
const BAND_COLOR = Color("c4182a")
const EDGE_COLOR = Color("ffd415")
const FONT_DATA = preload("res://ui/PixeloidSans-Bold.ttf")

# Visual shake must not consume the match's random sequence.
var _shake_rng = RandomNumberGenerator.new()
var _tween: SceneTreeTween
var _active = false
var _banner_x = 0.0
var _word_scale = 1.0

onready var _word = $Word
onready var _halves = [$Word/Upper, $Word/Lower]
onready var _bands = $Banner/Bands
onready var _banner_text = $Banner/Text


# Warm up the huge glyph atlas invisibly while the match loads, just like CounterMoment.
func _ready() -> void:
	_word.modulate.a = 0.01
	$Banner.visible = false
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	if not _active:
		visible = false


# `winner`: 1, 2, or 0 (draw).
func play(winner: int, word_text: String = "SLASH!", banner_text: String = "") -> void:
	stop()
	_active = true
	var from = -1.0 if winner == 1 else (1.0 if winner == 2 else 0.0)
	_configure_word(word_text)
	_layout_banner(winner, banner_text)

	visible = true
	$Banner.visible = banner_text != ""
	_word.modulate = Color.white
	_word.scale = Vector2(start_scale * _word_scale, start_scale * _word_scale)
	_word.position.x = SCREEN_CENTER + from * 120.0
	_set_gap(0.0)
	_set_shear(0.0)
	_follow_camera()

	var off = 280.0 if winner == 2 else -280.0
	if winner == 0:
		off = 0.0
	_bands.position.x = off
	_banner_text.rect_position.x = _banner_x + off * 0.5
	_banner_text.modulate.a = 0.0

	_tween = create_tween()
	_tween.tween_property(_word, "scale", Vector2(_word_scale, _word_scale), slam_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_word, "position:x", SCREEN_CENTER, slam_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_method(self, "_shake", 1.0, 0.0, cut_at - slam_time)
	_tween.tween_method(self, "_set_gap", 0.0, cut_width, 0.04)
	_tween.parallel().tween_method(self, "_set_shear", 0.0, 1.0, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if banner_text != "":
		_tween.parallel().tween_property(_bands, "position:x", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(_banner_text, "modulate:a", 1.0, 0.03)
		_tween.parallel().tween_property(_banner_text, "rect_position:x", _banner_x, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func stop() -> void:
	_active = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func set_shown(on: bool) -> void:
	if _active:
		visible = on


func _process(_delta: float) -> void:
	if visible:
		_follow_camera()


func _follow_camera() -> void:
	var camera = get_viewport().canvas_transform
	global_transform = camera.affine_inverse()
	_word.position.y = clamp(camera.xform(Vector2.ZERO).y - 3.0, HIGHEST, LOWEST)


func _configure_word(text: String) -> void:
	# Reuse the single pre-warmed 108px DynamicFont from the scene and scale for longer words
	# (zero runtime DynamicFont glyph-atlas rasterization on KO).
	_word_scale = 1.0
	if text.length() >= 10:
		_word_scale = 0.66
	elif text.length() >= 8:
		_word_scale = 0.78
	elif text.length() >= 7:
		_word_scale = 0.92
	for half in _halves:
		half.text = text
		var rest = Vector2(-316.0, -142.0)
		half.set_meta("rest", rest)
		half.rect_position = rest
		half.material.set_shader_param("start", 118.0)


func _layout_banner(winner: int, text: String) -> void:
	for old in _bands.get_children():
		_bands.remove_child(old)
		old.queue_free()
	if text == "":
		return
	_banner_text.text = text
	_banner_text.rect_size = Vector2.ZERO
	var sz = _banner_text.get_minimum_size()
	var h = sz.y
	if winner == 0:
		_banner_x = round((640.0 - sz.x) * 0.5)
		_banner_text.rect_position = Vector2(_banner_x, BANNER_TOP)
		var x0 = _banner_x - 16.0
		var x1 = _banner_x + sz.x + 16.0
		for b in [[x0 - 14.0, x0 - 6.0, EDGE_COLOR], [x0, x1, BAND_COLOR], [x1 + 6.0, x1 + 14.0, EDGE_COLOR]]:
			_add_band(b[0], b[1], BANNER_TOP, h, b[2], false)
		return

	var flip = winner == 2
	_banner_x = 640.0 - BANNER_MARGIN - sz.x if flip else BANNER_MARGIN
	_banner_text.rect_position = Vector2(_banner_x, BANNER_TOP)
	var end = BANNER_MARGIN + sz.x + 8.0
	for b in [[-40.0, end, BAND_COLOR], [end + 4.0, end + 12.0, EDGE_COLOR], [end + 16.0, end + 20.0, BAND_COLOR]]:
		_add_band(b[0], b[1], BANNER_TOP, h, b[2], flip)


func _add_band(x0: float, x1: float, top: float, h: float, color: Color, flip: bool) -> void:
	var pts = [Vector2(x0 + 10.0, top), Vector2(x1 + 10.0, top), Vector2(x1, top + h), Vector2(x0, top + h)]
	if flip:
		for i in range(4):
			pts[i].x = 640.0 - pts[i].x
	var p = Polygon2D.new()
	p.polygon = PoolVector2Array(pts)
	p.color = color
	_bands.add_child(p)


func _shake(amount: float) -> void:
	_word.position.x = SCREEN_CENTER + round(_shake_rng.randf_range(-5, 5) * amount)


func _set_gap(width: float) -> void:
	for half in _halves:
		half.material.set_shader_param("gap", width)


# Subtle shear along the diagonal cut, like the word was just severed in half.
func _set_shear(amount: float) -> void:
	_halves[0].rect_position = _halves[0].get_meta("rest") + Vector2(6.0, -1.0) * amount
	_halves[1].rect_position = _halves[1].get_meta("rest") - Vector2(6.0, -1.0) * amount
