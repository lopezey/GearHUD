# Without Your Only Select: click a side to change that pick.
# GEAR_STYLE picks the character select style (0 to 4). Modded fighters are optional.
var css
var skin
var good = true

func check(what, ok):
	step(("ok    " if ok else "BAD   ") + what)
	good = good and ok

func click(at, which = BUTTON_LEFT):
	at = at * OS.window_size / Vector2(640, 360)
	var move = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	yield(sec(0.1), "timeout")
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = which
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
	yield(sec(0.3), "timeout")

func at_card(n):
	return skin.to_global(Vector2(skin.cards[n][1], skin.cards[n][2] + (15 if skin.style == 0 else 0)))

func pick(n):
	yield(click(at_card(n)), "completed")
	for i in range(80):
		if css.loads_settled():
			break
		yield(sec(0.1), "timeout")
	yield(sec(0.5), "timeout")

func picked(p):
	var d = css.selected_characters.get(p)
	return d.get("name", "") if d is Dictionary else ""

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	main = get_node("/root/Main")
	look()
	var style = int(OS.get_environment("GEAR_STYLE"))
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("character_select_style", style)
	page.refresh_values()
	main._on_game_started(true)
	yield(sec(2), "timeout")
	css = main.get_node("%CharacterSelect")
	skin = css.get_node("GearSelect")
	check("no filter or stars of our own", skin._tabs.empty())
	check("style %d" % style, skin.style == (0 if style == 3 else style) and skin.slanted == (style == 3))
	var side = {1: Vector2(40, 110), 2: Vector2(600, 260 if style == 4 else 110)}
	var custom = 0
	for b in css.bttContainer.get_children():
		custom += int(css.isCustomChar(b.name))

	# changing picks
	yield(click(side[1]), "completed")
	check("nothing to change yet", css.current_player == 1)
	yield(pick(0), "completed")
	var one = picked(1)
	yield(pick(1), "completed")
	var two = picked(2)
	check("picked %s, %s" % [one, two], one != "" and two != "" and one != two and not css.go_button.disabled)
	yield(click(side[1] + Vector2(1, 0)), "completed")
	check("P1 cleared", picked(1) == "" and picked(2) == two and css.current_player == 1 and css.go_button.disabled)
	yield(sec(0.3), "timeout")
	check("P1 art gone", css.get_node("SelectionArt/LeftOffset").rect_position.x < -200)
	yield(shot("change_%d_cleared" % style), "completed")
	yield(pick(2), "completed")
	check("P1 is now %s" % picked(1), picked(1) != "" and picked(1) != one and picked(2) == two and not css.go_button.disabled)
	check("P1 art back", css.get_node("SelectionArt/LeftOffset").rect_position.x > 0)
	Input.parse_input_event(InputEventMouseMotion.new())
	yield(click(side[2], BUTTON_MIDDLE), "completed")
	yield(shot("change_%d_ready" % style), "completed")
	check("hint shows, mouse at %s" % skin.get_global_mouse_position(), skin.hint(1))
	yield(click(side[2]), "completed")
	check("P2 cleared", picked(2) == "" and picked(1) != "" and css.current_player == 2)
	yield(click(side[1]), "completed")
	yield(sec(0.3), "timeout")
	check("both cleared", picked(1) == "" and css.current_player == 1)
	yield(shot("change_%d_both" % style), "completed")
	if custom > 0:
		yield(pick(skin.cards.size() - 1), "completed")
		var modded = picked(1)
		yield(click(side[1]), "completed")
		check("modded %s cleared" % modded, css.isCustomChar(modded) and picked(1) == "" and css.current_player == 1)
	yield(pick(1), "completed")
	yield(pick(1), "completed")
	check("mirror: %s, %s, turn P%d, mouse %s, card %s, popup %s" % [picked(1), picked(2), css.current_player, skin.get_global_mouse_position(), at_card(1), skin._popup_open()], picked(1) == picked(2) and picked(1) != "" and not css.go_button.disabled)
	yield(click(Vector2(320, 344)), "completed")
	yield(sec(2.5), "timeout")
	check("match started", is_instance_valid(main.game) and main.game.is_inside_tree())
	step("change pick " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
