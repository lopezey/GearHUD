extends Node2D
# The full-screen COUNTER!, as in Strive: the whole word is simply there on the hit, a
# little wider than the screen, stays for most of a second, and is gone in three frames.
# Sits on the stage floor behind the fighters and ignores camera movement.

export var hold_until = 0.93
export var leave_time = 0.05

const SCREEN_CENTER = 320.0
const LOWEST = 262.0   # keeps the word above the action buttons
const HIGHEST = 190.0  # and below the health bars
const Art = preload("res://GearHUD/Art.gd")

var strive = false setget set_strive
var _tween: SceneTreeTween
var _leaving = false
var _warmup = 3  # frames spent drawing the word invisibly

onready var _word = $Word
onready var _label = $Word/Upper


# Draw the word once, invisibly, while the match loads. Building letters this big
# takes a moment, and that must not happen in the middle of a hit.
func _ready() -> void:
	process_priority = 201  # after CounterZoom, or the word would be zoomed too
	_apply_font()
	_word.modulate.a = 0.01


func set_strive(on: bool) -> void:
	if on != strive:
		strive = on
		if is_inside_tree():
			_apply_font()


# Both typefaces stand on the same floor line, with the C and the ! running off the sides.
func _apply_font() -> void:
	var font = Art.font(strive, 162 if strive else 117, 2)
	var tall = 1.0 if strive else 1.35
	var foot = font.get_ascent() if strive else 116.4
	_label.add_font_override("font", font)
	_label.rect_scale.y = tall
	_label.rect_size = Vector2.ZERO
	_label.rect_position = Vector2(-round(_label.get_minimum_size().x * 0.5), -foot * tall)


# `strength` (0..1) dims the letters while keeping their dark outline readable.
func play(strength: float = 1.0) -> void:
	stop()
	visible = true
	_word.modulate = Color.white
	_label.add_color_override("font_color", Color(strength, strength, strength))
	_follow_camera()
	_tween = create_tween()
	_tween.tween_interval(hold_until)
	_fade_away()


# Clear out early, for when the combo counter needs the space.
func leave() -> void:
	if not visible or _leaving:
		return
	_tween.kill()
	_tween = create_tween()
	_leaving = true
	_fade_away()


func _fade_away() -> void:
	_tween.tween_property(_word, "modulate:a", 0.0, leave_time).from(0.5)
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
	_word.position = Vector2(SCREEN_CENTER, clamp(camera.xform(Vector2.ZERO).y - 3.0, HIGHEST, LOWEST))
