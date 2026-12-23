# Ticks a character in Mod Options: only that side keeps its own health bar, and it is saved.
# Any modded character: python tests/test_in_game.py tests/own_bars.gd path/to/_Hacker.zip
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2), "timeout")
	main = get_node("/root/Main")
	var mo = main.get_node("ModOptions")
	var page = mo.menu.menus["GearHUD"]
	var picker = page.get_node("OptionList/own_bars_picker")
	mo.menu.show()
	mo.menu.show_menu(page)
	picker._toggle.pressed = true
	yield(sec(0.3), "timeout")
	var boxes = []
	for row in picker._rows.get_children():
		if row is CheckButton:
			boxes.append(row)
	print("CHK listed before character select ", boxes.size())
	mo.menu._close_clicked()
	main._on_game_started(true)
	yield(sec(2), "timeout")
	var css = main.get_node("%CharacterSelect")
	print("CHK known ", css.name_to_index.keys())
	picker.fill()
	boxes = []
	for row in picker._rows.get_children():
		if row is CheckButton:
			boxes.append(row)
	print("CHK listed after ", boxes.size(), " first shown as ", boxes[0].text.strip_edges() if boxes else "")
	mo.menu.show()
	mo.menu.show_menu(page)
	boxes = []
	for row in picker._rows.get_children():
		if row is CheckButton:
			boxes.append(row)
	var name = boxes[0].get_meta("character") if boxes.size() > 0 else "Ninja"
	if boxes.size() > 0:
		boxes[0].pressed = true
	else:
		picker._pick(true, name)
	yield(sec(0.3), "timeout")
	yield(shot("own_bars_menu"), "completed")
	mo.menu._close_clicked()
	var f = File.new()
	f.open("user://modoptions/GearHUD.json", File.READ)
	var saved = JSON.parse(f.get_as_text()).result.get("own_bars")
	f.close()
	print("CHK saved ", saved)
	for pick in [name, "Cowboy"]:
		for b in css.buttons:
			if is_instance_valid(b) and (b.name == pick or b.name.ends_with("__" + pick)):
				css._on_button_pressed(b)
				break
		for i in range(80):
			yield(sec(0.1), "timeout")
			if css.selected_characters[1 if pick == name else 2] != null:
				break
	css.go()
	yield(sec(5), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var good = picker.names(saved) == [name] and not hud.get_node("P1").visible and hud.get_node("P2").visible
	print("CHK picks ", css.selected_characters, " game ", main.game)
	var game_alpha = [main.get_node("%P1HealthBar").modulate.a, main.get_node("%P2HealthBar").modulate.a]
	print("CHK game bars ", game_alpha)
	good = good and game_alpha[0] == 1 and game_alpha[1] == 0
	yield(shot("own_bars_match"), "completed")
	page.set_option("own_bars", "[]")
	page.refresh_values()
	yield(sec(0.6), "timeout")
	good = good and hud.get_node("P1").visible
	mo.save_settings("GearHUD")
	print("CHK own bars ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
