extends Node2D
# COUNTER! slams in from the attacker's side, gets cut in two, then the halves slide
# apart. Sits on the stage floor and ignores camera movement.

export var slam_time = 0.08
export var cut_at = 0.18
export var hold_until = 0.62
export var leave_time = 0.16
export var start_scale = 1.45
export var cut_width = 3.0

const SCREEN_CENTER = 320.0
const LOWEST = 262.0   # keeps the word above the action buttons
const HIGHEST = 190.0  # and below the health bars
const Art = preload("res://GearHUD/Art.gd")
const LETTER_COLOR = Color(0.957, 0.945, 0.91, 1.0)

# Visual shake must not consume the match's random sequence.
var _shake_rng = RandomNumberGenerator.new()
var strive = false setget set_strive
var _tween: SceneTreeTween
var _from = 1.0
var _leaving = false
var _warmup = 3  # frames spent drawing the word invisibly

onready var _word = $Word
onready var _halves = [$Word/Upper, $Word/Lower]


# Draw the word once, invisibly, while the match loads. Building letters this big
# takes a moment, and that must not happen in the middle of a hit.
func _ready() -> void:
	_apply_font()
	_word.modulate.a = 0.01


func set_strive(on: bool) -> void:
	if on != strive:
		strive = on
		if is_inside_tree():
			_apply_font()


# Both typefaces stand on the same floor line and are cut corner to corner.
func _apply_font() -> void:
	var font = Art.font(strive, 150 if strive else 108, 2)
	var tall = 1.0 if strive else 1.35
	var foot = font.get_ascent() if strive else 107.4
	for half in _halves:
		half.add_font_override("font", font)
		half.rect_scale.y = tall
		var rest = Vector2(-318.0, -foot * tall)
		half.set_meta("rest", rest)
		half.rect_position = rest
		half.material.set_shader_param("start", foot - 4.0 if strive else 112.0)


# `side` is the player who landed the counter hit. `strength` (0..1) dims the
# letters while keeping their dark outline readable.
func play(side: int, strength: float = 1.0) -> void:
	stop()
	_from = -1.0 if side == 1 else 1.0
	visible = true
	_word.modulate = Color.white
	var fill = Color(LETTER_COLOR.r * strength, LETTER_COLOR.g * strength, LETTER_COLOR.b * strength, 1.0)
	for half in _halves:
		half.add_color_override("font_color", fill)
	_word.scale = Vector2(start_scale, start_scale)
	_word.position.x = SCREEN_CENTER + _from * 120
	_set_gap(0.0)
	_set_apart(0.0)
	_follow_camera()
	_tween = create_tween()
	_tween.tween_property(_word, "scale", Vector2.ONE, slam_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_word, "position:x", SCREEN_CENTER, slam_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_method(self, "_shake", 1.0, 0.0, cut_at - slam_time)
	_tween.tween_method(self, "_set_gap", 0.0, cut_width, 0.04)
	_tween.tween_interval(max(0.0, hold_until - cut_at - 0.04))
	_slide_away()


# Clear out early, for when the combo counter needs the space.
func leave() -> void:
	if not visible or _leaving:
		return
	_tween.kill()
	_word.scale = Vector2.ONE
	_word.position.x = SCREEN_CENTER
	_set_gap(cut_width)
	_tween = create_tween()
	_leaving = true
	_slide_away()


func _slide_away() -> void:
	_tween.tween_method(self, "_set_apart", 0.0, 1.0, leave_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_word, "modulate:a", 0.0, leave_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_tween.tween_callback(self, "hide")


func stop() -> void:
	_leaving = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func _process(_delta: float) -> void:
	if _warmup > 0:
		_warmup -= 1
		if _warmup == 0 and _tween == null:
			visible = false
	if visible:
		_follow_camera()


# Cancel the camera so the word keeps its size and stays centred on screen, then
# stand it on the floor, which is always y = 0 in the match.
func _follow_camera() -> void:
	var camera = get_viewport().canvas_transform
	global_transform = camera.affine_inverse()
	_word.position.y = clamp(camera.xform(Vector2.ZERO).y - 3.0, HIGHEST, LOWEST)


func _shake(amount: float) -> void:
	_word.position.x = SCREEN_CENTER + round(_shake_rng.randf_range(-5, 5) * amount)


func _set_gap(width: float) -> void:
	for half in _halves:
		half.material.set_shader_param("gap", width)


# The halves move along the cut, in opposite directions.
func _set_apart(amount: float) -> void:
	_halves[0].rect_position = _halves[0].get_meta("rest") + Vector2(150, -36) * amount
	_halves[1].rect_position = _halves[1].get_meta("rest") - Vector2(150, -36) * amount
