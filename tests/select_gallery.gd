# Pictures of the character select styles with both fighters picked.
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	main = get_node("/root/Main")
	yield(sec(2), "timeout")
	look()
	main._on_game_started(true)
	var css = main.get_node("%CharacterSelect")
	yield(sec(1), "timeout")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	for pick in ["Ninja", "Cowboy"]:
		for b in css.buttons:
			if is_instance_valid(b) and b.name == pick:
				css._on_button_pressed(b)
				break
		yield(sec(0.5), "timeout")
	for style in [[0, "character_select"], [1, "ggxx_select"], [2, "xrd_select"], [3, "alt_select"], [4, "ultimax_select"]]:
		page.set_option("character_select_style", style[0])
		page.refresh_values()
		yield(sec(1), "timeout")
		yield(shot(style[1]), "completed")
	print("CHK selected ", css.selected_characters)
	get_tree().quit()
