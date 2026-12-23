# The "Look preset" menu: sets every style setting, follows changes made by hand, and is saved.
var good = true

func check(what, ok):
	good = good and ok
	print("CHK ", "ok   " if ok else "FAIL ", what)

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2.0), "timeout")
	main = get_node("/root/Main")
	var mo = main.get_node("ModOptions")
	var page = mo.menu.menus["GearHUD"]
	var sets = load("res://GearHUD/LookPreset.gd").SETS
	page.set_option("ko", false)  # an on/off switch must survive
	page.refresh_values()
	mo.menu.show()
	mo.menu.show_menu(page)
	yield(sec(0.3), "timeout")
	check("starts as custom", page.current_values.look_preset == 0)
	for pick in [2, 1, 2]:
		page.nodes.look_preset.option_changed(pick)  # what a click does
		var right = page.current_values.look_preset == pick and page.current_values.ko == false
		for key in sets[pick]:
			right = right and page.current_values[key] == sets[pick][key]
		check("preset %d" % pick, right and page.needs_to_save)
	page.scroll_vertical = 0
	yield(sec(0.3), "timeout")
	yield(shot("look_preset"), "completed")
	page.nodes.combo_style.option_changed(0)
	check("a change by hand shows Custom", page.current_values.look_preset == 0)
	page.nodes.combo_style.option_changed(1)
	check("changing it back shows Strive", page.current_values.look_preset == 2)
	mo.save_settings("GearHUD")
	page.nodes.text_font.option_changed(0)
	mo.load_settings("GearHUD")
	check("saved and loaded", page.current_values.look_preset == 2 and page.current_values.text_font == 1 and page.current_values.ko == false)
	page.nodes.look_preset.option_changed(0)
	check("picking Custom changes nothing", page.current_values.text_font == 1)
	mo.menu.hide()
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	check("match uses it", main.get_node("HudLayer/HudLayer/GearHud/P1/Health")._strive)
	# Leave this copy of the game with its default settings for the next test.
	for key in page.default_schema:
		if not page.nodes[key].ignore:
			page.set_option(key, page.default_schema[key])
	page.refresh_values()
	mo.save_settings("GearHUD")
	print("CHK look preset ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
