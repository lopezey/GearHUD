# Tests the KO moment: SLASH! on P1 win, F2 restore of vanilla WinLabel,
# PERFECT on P2 zero-damage win, and Mod Options ko=false toggle.
func _ko():
	return game.get_child(1)

func _page():
	return main.get_node("ModOptions").menu.menus["GearHUD"]

func _set(key, val):
	_page().set_option(key, val)
	_page().refresh_values()

func _wait_ko():
	var t = 0
	while not game.game_finished and t < 180:
		t += 1
		yield(get_tree(), "physics_frame")
	yield(sec(0.28), "timeout")

func run():
	# 1. Standard P1 KO -> SLASH! + PLAYER 1 WIN, vanilla WinLabel faded.
	yield(boot("Ninja", "Cowboy", {"char_distance": 22, "starting_meter": "2.0"}), "completed")
	game.p1.hp = int(game.p1.MAX_HEALTH * 0.68)
	game.p1.trail_hp = game.p1.hp
	game.p2.hp = 40
	game.p2.trail_hp = int(game.p2.MAX_HEALTH * 0.34)
	yield(turn("GroundedKick", null, "Wait", null), "completed")
	yield(_wait_ko(), "completed")
	var ko = _ko()
	print("CHK ko_p1 | visible=", ko.visible, " word=", ko.get_node("Word/Upper").text,
		" banner=", ko.get_node("Banner/Text").text, " win_a=", main.get_node("%WinLabel").modulate.a)
	yield(shot("ko_p1"), "completed")

	# 2. F2 swaps back to vanilla WinLabel and hides KO moment; F2 again restores it.
	yield(key(KEY_F2), "completed")
	yield(get_tree(), "physics_frame")
	print("CHK ko_f2_off | visible=", ko.visible, " win_a=", main.get_node("%WinLabel").modulate.a)
	yield(key(KEY_F2), "completed")
	yield(get_tree(), "physics_frame")
	print("CHK ko_f2_on | visible=", ko.visible, " win_a=", main.get_node("%WinLabel").modulate.a)

	# 3. P2 full-HP KO -> PERFECT + PLAYER 2 WIN on right side.
	yield(boot("Ninja", "Cowboy", {"char_distance": 22, "starting_meter": "2.0"}), "completed")
	game.p1.hp = 40
	game.p1.trail_hp = int(game.p1.MAX_HEALTH * 0.3)
	yield(turn("Wait", null, "HSlash", null), "completed")
	yield(_wait_ko(), "completed")
	ko = _ko()
	print("CHK ko_p2_perfect | visible=", ko.visible, " word=", ko.get_node("Word/Upper").text,
		" banner=", ko.get_node("Banner/Text").text)
	yield(shot("ko_p2_perfect"), "completed")

	# 4. Mod Options ko=false -> KO moment stays hidden, vanilla WinLabel stays visible.
	_set("ko", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 22}), "completed")
	game.p2.hp = 40
	yield(turn("GroundedKick", null, "Wait", null), "completed")
	yield(_wait_ko(), "completed")
	ko = _ko()
	print("CHK ko_opt_off | visible=", ko.visible, " win_a=", main.get_node("%WinLabel").modulate.a)

	get_tree().quit()
