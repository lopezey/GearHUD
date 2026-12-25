# Gyre puts its own art on character select. Needs Gyre.zip; the game's must stay hidden under it,
# and pointing at the list once both have picked must not change who is shown.
var good = true
var css
var skin
func move_to(at):
	at = at * OS.window_size / Vector2(640, 360)
	var m = InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
func press(b):
	var at = b.get_global_rect().position + Vector2(20, 15)
	move_to(at)
	yield(sec(0.15), "timeout")
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = BUTTON_LEFT
		e.pressed = down
		e.position = at * OS.window_size / Vector2(640, 360)
		e.global_position = e.position
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
	yield(sec(1), "timeout")
	for i in range(80):
		if css.loads_settled():
			break
		yield(sec(0.1), "timeout")
	yield(sec(1.5), "timeout")
func find(t):
	for b in css.bttContainer.get_children():
		if b is Button and b.text == t:
			return b
func check(what, ok):
	step(("ok    " if ok else "BAD   ") + what)
	good = good and ok
func shown():
	return css.get_node("%P2Display/%CharacterLabel").text
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	main = get_node("/root/Main")
	main._on_game_started(true)
	yield(sec(2), "timeout")
	css = main.get_node("%CharacterSelect")
	yield(press(find("Ninja")), "completed")
	yield(press(find("Gyre")), "completed")
	var art = css.get_node("SelectionArt/%CharacterRight")
	check("one Gyre", art.self_modulate.a == 0 and art.modulate.a == 1 and art.get_child_count() == 1)
	yield(shot("own_art"), "completed")
	move_to(find("Robot").get_global_rect().position + Vector2(20, 15))
	yield(sec(0.5), "timeout")
	check("still shows %s" % shown(), shown() == "Gyre")
	yield(shot("own_art_hover"), "completed")
	if not css.has_method("_cc_build"):
		css.get_node("GearSelect")._change.deselect(2)
		yield(sec(0.5), "timeout")
		move_to(find("Wizard").get_global_rect().position + Vector2(20, 15))
		yield(sec(0.3), "timeout")
		check("pointing works again: %s" % shown(), shown() == "Wizard")
		yield(press(find("Robot")), "completed")
		check("Robot's art", art.self_modulate.a == 1 and art.modulate.a == 1 and art.get_child_count() == 0)
		yield(shot("own_art_after"), "completed")
	step("own select art " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
