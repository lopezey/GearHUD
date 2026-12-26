# The order of the character select styles in Mod Options, and the names on the portraits.
var good = true

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	main = get_node("/root/Main")
	yield(sec(2), "timeout")
	look()
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	var node = page.nodes["character_select_style"]
	var lines = []
	for i in range(node.optionbutton.get_item_count()):
		lines.append(node.optionbutton.get_item_text(i))
	check("the list %s" % [lines], lines == ["Strive", "Strive (Alt)", "GGXX Wheel", "Xrd Rev 2", "Ultimax"])
	# What people saved before there was a second Strive still means the same.
	for old in [[0, "Strive"], [1, "GGXX Wheel"], [2, "Xrd Rev 2"], [3, "Strive (Alt)"], [4, "Ultimax"]]:
		page.set_option("character_select_style", old[0])
		check("%d is %s" % old, node.optionbutton.text == old[1])
	for line in range(5):
		node.optionbutton.select(line)
		node.optionbutton.emit_signal("item_selected", line)
		check("line %d saves %s" % [line, page.current_values["character_select_style"]], page.current_values["character_select_style"] == [0, 3, 1, 2, 4][line] and node.optionbutton.selected == line)
	main._on_game_started(true)
	yield(sec(1), "timeout")
	for names in [true, false]:
		page.set_option("portrait_names", names)
		for style in range(5):
			page.set_option("character_select_style", style)
			page.refresh_values()
			yield(sec(0.4), "timeout")
			var skin = main.get_node("%CharacterSelect").get_node("GearSelect")
			check("style %d names %s" % [style, names], skin.names == names and skin.style == (0 if style == 3 else style) and skin.slanted == (style == 3))
			yield(shot("names_%d_%s" % [style, "on" if names else "off"]), "completed")
	step("select names " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
