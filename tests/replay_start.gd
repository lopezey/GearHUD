# How long a replay takes to get going, for one opened from the list and for the restart that
# follows a knockout, with each Replay intro setting: 0 full, 1 short, 2 off. For the plain game's times: an empty mod zip with --stock.
const SLACK = 350  # ms over the plain game's own wait: half a second when opened, none after

func run():
	yield(boot("Ninja", "Cowboy", {}), "completed")
	yield(sec(8.0), "timeout")  # past the intro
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
	var look = 1 if OS.get_environment("GEAR_LOOK") == "1" else 0
	for mode in ([0, 1, 2] if page != null else [2]):
		if page != null:
			page.set_option("replay_intro", mode)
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
				if now > 11000 or (fresh and main.game.current_tick > first + 5):
					break
			var took = OS.get_ticks_msec() - from
			print("CHK mode ", mode, " ", route, ": built in ", up, " ms, then ", took - up, " ms until the first move is under way, intro ", intro)
			var waits = mode == 0 and route == "opened"
			good = good and (took - up > 7000 if waits else took - up < SLACK + (500 if route == "opened" else 0))
			good = good and intro == (mode != 2 and route == "opened")
			good = good and not get_node("/root/Global").frame_advance
			yield(sec(0.5), "timeout")
			if route == "opened":
				yield(shot("replay_start_%d_%d" % [look, mode]), "completed")
	print("CHK replay start ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
