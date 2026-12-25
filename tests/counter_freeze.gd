# The big COUNTER! in a replay: how long it stays, that the fighters nearly freeze and carry
# on, that the replay ends the same as the match, and that leaving mid-freeze unpauses.
var good = true

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func _facts(g):
	return str([g.p1.hp, g.p2.hp, g.p1.get_pos(), g.p2.get_pos(), g.current_tick])

func _replay():
	var first = main.game
	first.buffer_playback = true
	while main.game == first or not is_instance_valid(main.game):
		yield(get_tree(), "idle_frame")
	game = main.game

func run():
	var pause = get_node("/root/Global")
	yield(boot(), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("round_start", false)
	page.set_option("counter_size", 1)
	page.refresh_values()
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	for i in range(2):
		yield(turn("Wait", null, "Wait", null), "completed")
	yield(turn("GroundedPunch", null, "VSlash", null), "completed")
	var live_pause = false
	for i in range(3):
		yield(turn("Wait", null, "Wait", null), "completed")
		live_pause = live_pause or pause.frame_advance
	while not game.is_waiting_on_player():
		yield(get_tree(), "idle_frame")
	check("a live match never freezes", not live_pause)
	var live = _facts(game)
	yield(_replay(), "completed")
	# The HUD may add its word a frame after the replay's match appears.
	while not "hold_until" in game.get_child(0):
		yield(get_tree(), "idle_frame")
	var word = game.get_child(0)
	var shown = 0.0
	var frozen = 0.0
	var ticks = [-1, -1]
	var last = OS.get_ticks_usec()
	for i in range(400):
		yield(get_tree(), "idle_frame")
		var now = OS.get_ticks_usec()
		# By the game's clock, which a busy computer cannot stretch. While a match loads the word
		# is drawn too, but far too faint to see.
		if is_instance_valid(word) and word.visible and word._word.modulate.a > 0.02:
			shown += get_process_delta_time()
		if pause.frame_advance:
			frozen += (now - last) / 1000000.0
			if ticks[0] < 0:
				ticks[0] = game.current_tick
			ticks[1] = game.current_tick
		last = now
		if shown > 0.0 and not word.visible:
			break
	check("stays about 0.95 s: %.2f" % shown, abs(shown - 0.96) < 0.12)
	check("freezes for about half a second: %.2f, %d steps" % [frozen, ticks[1] - ticks[0]], abs(frozen - 0.5) < 0.1 and ticks[1] - ticks[0] in [2, 3, 4])
	yield(sec(1.0), "timeout")
	check("not left paused", not pause.frame_advance)
	check("ends as the match did %s %s" % [live, _facts(main.game)], live == _facts(main.game))
	# Leaving in the middle of it.
	yield(_replay(), "completed")
	for i in range(300):
		if pause.frame_advance:
			break
		yield(get_tree(), "idle_frame")
	check("frozen again", pause.frame_advance)
	yield(boot(), "completed")
	yield(turn("Wait", null, "Wait", null), "completed")
	yield(sec(0.5), "timeout")
	check("a new match is not paused, and moves", not pause.frame_advance and game.current_tick > 0)
	step("counter freeze " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
