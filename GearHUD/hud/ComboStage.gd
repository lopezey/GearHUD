extends Node2D
# The combo counters, and Strive's REVERSAL. They belong to the match and not to the HUD, so that the fighters are
# drawn over them, as in Guilty Gear. They ignore the camera, like the big COUNTER!.

const COMBO = preload("res://GearHUD/hud/Combo.tscn")
const Art = preload("res://GearHUD/Art.gd")
const PALE = Color(0.93, 0.93, 0.94, 0.85)

var offset = Vector2.ZERO
var popups = []  # the HUD's own, player 1 first
var _look = null
var _faded = []


func _init() -> void:
	name = "GearCombo"
	z_index = -4  # over the big COUNTER!, under the fighters
	for side in [1, 2]:
		var counter = COMBO.instance()
		counter.flip = side == 2
		add_child(counter)
	for side in [1, 2]:
		var word = Sprite.new()
		word.centered = false
		word.show_behind_parent = true  # and so behind the numbers
		word.visible = false
		add_child(word)
		_faded.append(word)


func _ready() -> void:
	process_priority = 201  # after CounterZoom, or the numbers would be zoomed too


func show_state(state: Dictionary, look: Array, on: bool, snap: bool) -> void:
	for side in [1, 2]:
		var counter = get_child(side - 1)
		if look != _look:
			counter.set_strive(look[0])
			counter.set_art(look[1])
		if not on:
			counter.show_combo(0, 0, true)
			continue
		var p = state[side]
		counter.set_words(state.combo_words)
		counter.show_combo(p.combo, p.combo_damage, snap, state.combo_style, state.combo_scale, p.combo_dmg_text)
	_look = look
	_place()


# Without the combo numbers there may still be a REVERSAL to show.
func set_shown(combos: bool) -> void:
	visible = combos
	for popup in popups:
		visible = visible or popup.faded_at != null and popup.is_visible_in_tree()


func _process(_delta: float) -> void:
	_place()
	for i in range(popups.size()):
		_show_faded(_faded[i], popups[i])


# Strive's REVERSAL is pale and plain, and the fighters pass in front of it.
func _show_faded(word: Sprite, popup: Node2D) -> void:
	word.visible = popup.faded_at != null and popup.is_visible_in_tree()
	if word.visible:
		if word.texture == null:
			word.texture = Art.tex("reversal")
		word.position = popup.faded_at + popup.position
		word.modulate = Color(PALE.r, PALE.g, PALE.b, PALE.a * popup.modulate.a)


func _place() -> void:
	global_transform = get_viewport().canvas_transform.affine_inverse() * Transform2D(0.0, offset)
