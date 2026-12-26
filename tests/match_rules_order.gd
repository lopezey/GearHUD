var good = true

func check(what, ok):
	step(("ok    " if ok else "BAD   ") + what)
	good = good and ok

func names(css):
	var out = []
	for c in css.get_children():
		if not c.name.begins_with("Gear"):
			out.append(c.name)
	return out

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2), "timeout")
	main = get_node("/root/Main")
	look()
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("character_select_style", 0)
	page.refresh_values()
	main._on_game_started(true)
	yield(sec(1.5), "timeout")
	var css = main.get_node("%CharacterSelect")
	var first = names(css)
	for style in [4, 0, 1, 3, 2, 0, 4, 1, 4, 3, 0]:
		page.set_option("character_select_style", style)
		page.refresh_values()
		yield(sec(0.3), "timeout")
		if style == 4:
			css.get_node("GearSelect")._rules.toggle.emit_signal("pressed")
			yield(sec(0.2), "timeout")
		if not style in [0, 3]:
			continue
		var skin = css.get_node("GearSelect")
		var panel = css.game_settings_panel_container
		check("style %d: header over the window (%d, %d, %d)" % [style, skin._rules.get_index(), panel.get_index(), skin.get_index()], skin._rules.get_index() < skin.get_index() and panel.get_index() < skin.get_index())
		check("style %d: the game's own order kept" % style, names(css) == first)
	var skin = css.get_node("GearSelect")
	skin._rules.toggle.emit_signal("pressed")
	yield(sec(0.3), "timeout")
	yield(shot("rules_closed"), "completed")
	skin._rules.toggle.emit_signal("pressed")
	yield(sec(0.3), "timeout")
	yield(shot("rules_open"), "completed")
	step("match rules order " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
