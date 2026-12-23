# Another mod, such as Your Only HUD, can switch Gear HUD's match HUD off to show its own.
# The character select has its own setting and must stay.
# With Your Only HUD: python tests/test_in_game.py tests/hud_switched_off.gd path/to/YourOnlyHUD.zip
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2), "timeout")
	main = get_node("/root/Main")
	var adapter
	for child in main.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://GearHUD/Adapter.gd":
			adapter = child
	if get_node_or_null("/root/Main/%CustomizationScreen/HBoxContainer/HUDStyles") == null:
		adapter.set_enabled(false)  # stand in for the other mod
	else:
		print("CHK with Your Only HUD")
	print("CHK match HUD enabled=", adapter.enabled)
	main._on_game_started(true)
	yield(sec(1), "timeout")
	var css = main.get_node("%CharacterSelect")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	var good = css.has_node("GearSelect")
	print("CHK select shown=", good)
	yield(shot("select_other_hud"), "completed")
	page.set_option("character_select", false)
	page.refresh_values()
	yield(sec(0.4), "timeout")
	good = good and not css.has_node("GearSelect")
	page.set_option("character_select", true)
	page.refresh_values()
	yield(sec(0.4), "timeout")
	good = good and css.has_node("GearSelect")
	for pick in ["Ninja", "Cowboy"]:
		for b in css.buttons:
			if is_instance_valid(b) and b.name == pick:
				css._on_button_pressed(b)
				break
		yield(sec(0.3), "timeout")
	css.go()
	yield(sec(2.5), "timeout")
	print("CHK match gear hud shown=", main.get_node("HudLayer/HudLayer/GearHud").visible)
	yield(shot("match_other_hud"), "completed")
	# Your Only HUD puts the game's bars back and leaves the pop-ups on.
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	good = good and is_instance_valid(main.game) and not hud.get_node("P1").is_visible_in_tree() and hud.visible == adapter.enabled
	print("CHK switched off ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
