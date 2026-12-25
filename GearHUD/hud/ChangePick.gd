extends Node2D
# Click a fighter's side on character select to change that pick (local matches). Your Only
# Select does this itself, so none of it is used when that mod is on.

const ART_HIDDEN_X = {1: -240.0, 2: 880.0}  # where the game keeps select art before it slides in

var css
var skin
var _sides = {}
var _slides = {}
var _held = false  # both have picked: pointing at the list no longer swaps the fighters shown
var _over = {1: false, 2: false}  # the mouse is on that side's small portrait


func setup(new_skin) -> void:
	skin = new_skin
	css = skin.css
	skin.add_child(self)
	for p in [1, 2]:
		var b = Button.new()
		b.self_modulate.a = 0
		b.focus_mode = Control.FOCUS_NONE
		b.visible = false
		b.rect_position = Vector2(8 if p == 1 else 462, 40) if skin.style > 0 else Vector2(8 if p == 1 else 454, 26)
		b.rect_size = Vector2(170, 268) if skin.style > 0 else Vector2(178, 168)
		b.connect("pressed", self, "deselect", [p])
		add_child(b)
		_sides[p] = b


func picked(p) -> bool:
	return css.selected_characters.get(p) is Dictionary


func hint(p) -> bool:
	return _sides[p].visible and _sides[p].is_hovered()


# A side with no pick, whose turn it isn't: it still holds the last fighter shown there.
func empty(p) -> bool:
	return css.singleplayer and not picked(p) and p != css.current_player


func _exit_tree() -> void:
	_hold(false)


func _hold(on: bool) -> void:
	if on == _held or not is_instance_valid(css):
		return
	_held = on
	for b in css.buttons:
		if is_instance_valid(b) and b.is_connected("mouse_entered", css, "_on_button_mouse_entered") == on:
			if on:
				b.disconnect("mouse_entered", css, "_on_button_mouse_entered")
			else:
				b.connect("mouse_entered", css, "_on_button_mouse_entered", [b])


func refresh(popup: bool) -> void:
	var both = picked(1) and picked(2)
	_hold(css.singleplayer and both)
	if css.singleplayer and both and css.go_button.disabled:
		# The game takes P1's pick to always be the first of the two.
		css.current_player = 2
		for b in css.buttons:
			if is_instance_valid(b):
				b.disabled = true
		css.go_button.disabled = false
	for p in [1, 2]:
		var b = _sides[p]
		b.visible = css.singleplayer and picked(p) and not popup and css.loads_settled()
		var anim = css.get_node("SelectionArt/%" + ("Left" if p == 1 else "Right") + "AnimPlayer")
		if _slides.has(p) and anim.is_playing():
			_stop(p)  # someone new is sliding in
		# The button lies over the small portrait, which the game shows on hover.
		var display = css.get_node("%%P%dDisplay" % p)
		var portrait = display.get_node("%CharacterPortrait")
		var over = hint(p) and portrait.get_global_rect().has_point(portrait.get_global_mouse_position())
		if over != _over[p] and display.has_method("_on_portrait_mouse_entered"):
			_over[p] = over
			display.call("_on_portrait_mouse_entered" if over else "_on_portrait_mouse_exited")


func _stop(p) -> void:
	if _slides.has(p):
		_slides[p].kill()
		_slides.erase(p)


func deselect(p) -> void:
	if not css.singleplayer or not picked(p) or not css.loads_settled():
		return
	css.selected_characters[p] = null
	for b in css.buttons:
		if is_instance_valid(b):
			b.disabled = false
	css.go_button.disabled = true
	css.current_player = 1 if not picked(1) else 2
	css.selecting_label.text = "P%d SELECT YOUR CHARACTER" % css.current_player
	css.selecting_label.modulate = Color.dodgerblue if css.current_player == 1 else Color.red
	_slide_away(p)


func _slide_away(p) -> void:
	var art = css.get_node("SelectionArt")
	var side = "Left" if p == 1 else "Right"
	# Some fighters (Gyre) put their own picture on the game's and only tidy up when the
	# screen closes. It would stay there for whoever is picked next.
	var rect = art.get_node("%Character" + side)
	rect.self_modulate.a = 1.0
	for child in rect.get_children():
		child.queue_free()
	var loading = art.get_node("%" + side + "LoadingAnimPlayer")
	for c in loading.get_signal_connection_list("animation_started"):
		loading.disconnect("animation_started", c.target, c.method)
	if not art.visible:
		return
	art.get_node("%" + side + "AnimPlayer").stop(true)  # the next one plays from its start
	BorderManager.set_border_color(p, BorderManager.menu_color)
	_stop(p)
	_slides[p] = create_tween()
	_slides[p].tween_property(art.get_node(side + "Offset"), "rect_position:x", ART_HIDDEN_X[p], 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
