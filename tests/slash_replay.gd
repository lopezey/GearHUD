# A real knockout with the Strive art: SLASH! shows, shows again in the replay
# that follows, and leaves before that restarts.
func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("text_font", 1)
	page.set_option("hud_art", 1)
	page.set_option("round_start", false)
	page.refresh_values()
	var good = true
	var ko
	# A real knockout. The game swaps in the replay soon after, so look right away.
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	game.p1.hp -= 200
	game.p2.hp = 1
	yield(turn("GroundedPunch", null, "Wait", null), "completed")
	for i in range(180):
		if game.game_finished:
			break
		yield(get_tree(), "physics_frame")
	yield(sec(0.7), "timeout")
	ko = game.get_child(1)
	good = good and ko.visible and ko._slash.visible and ko.frame.is_visible_in_tree()
	yield(shot("slash_real"), "completed")
	# Then the replay: SLASH! again, and once it has left, the game's own winner text.
	var first = game
	for i in range(400):
		if main.game != first and is_instance_valid(main.game):
			break
		yield(get_tree(), "physics_frame")
	# The replay starts from full health, unlike the match above.
	var weak = false
	for i in range(900):
		var g = main.game
		if is_instance_valid(g) and g != first and is_instance_valid(g.p2):
			if not weak and g.current_tick in [1, 2, 3]:
				weak = true
				g.p1.hp -= 200
				g.p2.hp = 1
			if weak and g.game_finished:
				break
		yield(get_tree(), "physics_frame")
	print("CHK replay reached the knockout ", weak and main.game.game_finished)
	yield(sec(0.6), "timeout")
	ko = main.game.get_child(1)
	good = good and weak and ko.visible and ko._slash.visible
	# The game plays the replay again two seconds after the hit. SLASH! must be gone by then.
	var swept = false
	for i in range(200):
		if not is_instance_valid(ko) or not ko.visible:
			break
		swept = swept or ko.swept
		yield(get_tree(), "idle_frame")
	print("CHK left before the replay restarts ", swept)
	good = good and swept
	print("CHK slash replay ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
