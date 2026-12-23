# How long a replay takes to get going, for one opened from the list and for the restart that
# follows a knockout. For the plain game's times: an empty mod zip with --stock.
const SLACK = 350  # ms over the plain game's own wait: half a second when opened, none after

func run():
	yield(boot("Ninja", "Cowboy", {}), "completed")
	yield(sec(3.8), "timeout")  # past the intro
	for i in range(2):
		yield(turn("GroundedPunch", null, "Wait", null), "completed")
	var replays = get_node("/root/ReplayManager")
	var page = null
	if main.has_node("ModOptions"):
		page = main.get_node("ModOptions").menu.menus.get("GearHUD")
	var first = 99999
	for side in [1, 2]:
		for tick in replays.frames[side]:
			first = min(first, tick)
	var good = true
	for look in ([0, 1] if page != null else [0]):
		if page != null:
			page.set_option("text_font", look)
			page.set_option("hud_art", look)
			page.refresh_values()
			yield(sec(0.3), "timeout")
		for route in ["opened", "restart"]:
			var old = main.game.get_instance_id()
			main.game.set_physics_process(false)  # or the old match ends the playback
			replays.frames.finished = true
			replays.playback = true
			var from = OS.get_ticks_msec()
			if route == "opened":
				replays.replaying_ingame = false
				var data = main.match_data.duplicate(true)
				data["replay"] = true
				main._on_match_ready(data)
			else:
				main.game.start_playback()
			var up = 0
			var intro = false
			while true:
				yield(get_tree(), "idle_frame")
				var now = OS.get_ticks_msec() - from
				var fresh = is_instance_valid(main.game) and main.game.get_instance_id() != old
				if fresh and up == 0:
					up = now
				intro = intro or main.get_node("HudLayer/HudLayer").has_node("GearRoundStart")
				if now > 5000 or (fresh and main.game.current_tick > first + 5):
					break
			var took = OS.get_ticks_msec() - from
			print("CHK look ", look, " ", route, ": built in ", up, " ms, then ", took - up, " ms until the first move is under way, intro ", intro)
			good = good and took - up < SLACK + (500 if route == "opened" else 0)
			good = good and intro == (page != null and route == "opened")
			yield(sec(0.5), "timeout")
			if route == "opened":
				yield(shot("replay_start_%d" % look), "completed")
	print("CHK replay start ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
