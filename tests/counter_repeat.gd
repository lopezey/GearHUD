# Counters back to back. In a replay only the first gets the zoom, voice and big word;
# in a live match they all do.
var good = true

func check(what, ok):
	good = good and ok
	print("CHK ", "ok   " if ok else "FAIL ", what)

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var watcher
	for c in main.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("GearHUD/Watcher.gd"):
			watcher = c
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("round_start", false)
	page.refresh_values()
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(0.3), "timeout")
	watcher.set_physics_process(false)  # the hits below are handed over by hand
	var f = game.p2
	var state = f.current_state()
	var hitbox = state.get("hitbox")
	var replays = get_node("/root/ReplayManager")
	var art = load("res://GearHUD/Art.gd").available()
	if art:
		page.set_option("voice", 1)
		page.refresh_values()
	# [replay, size menu, pause before, damage, big word, zoom, voice]
	for n in [[true, 0, 0.0, 150, true, true, true], [true, 0, 0.4, 150, false, false, false], [true, 0, 0.4, 40, false, false, false],
			[true, 0, 1.4, 150, true, true, true], [true, 0, 2.1, 40, false, false, true], [true, 0, 0.3, 40, false, false, false],
			[true, 0, 0.3, 150, true, true, true], [true, 1, 0.3, 150, true, false, false],
			[false, 0, 0.2, 150, true, false, true], [false, 0, 0.2, 150, true, false, true]]:
		page.set_option("counter_size", n[1])
		page.refresh_values()
		yield(sec(n[2] + 0.01), "timeout")
		watcher._counter.stop()
		watcher._zoom.stop()
		hud.clear_small_counter(1)
		hitbox.damage = n[3]
		replays.playback = n[0]
		watcher._show_counter(1, f, state)
		var talks = watcher._voices.has("counter") and watcher._voices["counter"].playing
		var got = [watcher._counter.visible, watcher._zoom._time >= 0.0, talks]
		check("%s -> %s" % [n, got], got == [n[4], n[5], n[6] and art] and hud._small[1].visible != n[4])
		replays.playback = false
		yield(sec(0.05), "timeout")
		watcher._hush()
		yield(sec(0.05), "timeout")
	print("CHK counter repeat ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
