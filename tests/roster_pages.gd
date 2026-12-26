# With more fighters than fit, the arrows and wheel reach everyone in every style.
# Buttons stand in for modded fighters.
var skin
var good = true
func check(what, ok):
	step(("ok    " if ok else "BAD   ") + what)
	good = good and ok
func click(at):
	at = at * OS.window_size / Vector2(640, 360)
	var move = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	yield(sec(0.1), "timeout")
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
	yield(sec(0.3), "timeout")
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	main = get_node("/root/Main")
	look()
	main._on_game_started(true)
	yield(sec(2), "timeout")
	var css = main.get_node("%CharacterSelect")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	skin = css.get_node("GearSelect")
	check("one page", skin.pages == 1 and skin._arrows[0].disabled and skin._arrows[1].disabled)
	yield(shot("pages_one"), "completed")
	for i in range(70):
		var b = Button.new()
		b.text = "Test %d" % i
		b.rect_min_size = Vector2(72, 40)
		css.bttContainer.add_child(b)
	for style in [0, 1, 2, 3, 4]:
		page.set_option("character_select_style", style)
		page.refresh_values()
		yield(sec(0.6), "timeout")
		skin = css.get_node("GearSelect")
		var seen = skin.cards.size()
		yield(shot("pages_%d_first" % style), "completed")
		while skin.page < skin.pages - 1:
			var was = skin.page
			yield(click(skin._arrows[1].get_global_rect().position + skin._arrows[1].rect_size * 0.5), "completed")
			if skin.page != was + 1:
				break
			seen += skin.cards.size()
			if skin.page == 1:
				yield(shot("pages_%d_second" % style), "completed")
		check("style %d: %d of 75 over %d pages" % [style, seen, skin.pages], seen == 75 and skin._arrows[1].disabled)
		yield(click(skin._arrows[0].get_global_rect().position + skin._arrows[0].rect_size * 0.5), "completed")
		check("back", skin.page == skin.pages - 2)
	step("roster pages " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
