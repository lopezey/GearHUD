# Benchmark the same deterministic singleplayer opening with and without GearHUD.
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	main = get_node("/root/Main")
	yield(sec(2), "timeout")
	var menus = main.get_node_or_null("ModOptions")
	var hud = main.get_node_or_null("HudLayer/HudLayer/GearHud")
	for i in range(7):
		var intro_on = i % 2 == 0
		if hud != null:
			menus.menu.menus["GearHUD"].current_values["round_start"] = intro_on
		var data = {"singleplayer": true, "selected_characters": {1: {"name":"Ninja"}, 2: {"name":"Cowboy"}}, "selected_styles": {1:null, 2:null}, "seed": 7}
		data.merge(_panel(main).get_data())
		main.hide_main_menu(true)
		yield(VisualServer, "frame_post_draw")
		var t = OS.get_ticks_usec()
		main._on_match_ready(data)
		var last = t
		var peak = 0
		var start = -1
		var ready = -1
		var overlay = false
		for j in range(120):
			yield(VisualServer, "frame_post_draw")
			var now = OS.get_ticks_usec()
			peak = max(peak, now - last)
			last = now
			if is_instance_valid(main.game) and main.game != game and main.game.game_started:
				if start < 0:
					start = now - t
				if ready < 0 and main.game.is_waiting_on_player():
					ready = now - t
			overlay = overlay or main.has_node("HudLayer/HudLayer/GearRoundStart")
			if now - t > 350000 and ready >= 0:
				break
		game = main.game
		if ready < 0 or get_node("/root/Global").frame_advance or overlay != (hud != null and intro_on):
			print("CHK FAIL match ", i, " ready=", ready, " overlay=", overlay)
			get_tree().quit(1)
			return
		print("CHK ",i," hud=",hud != null," intro=",overlay," started_ms=",start/1000.0," ready_ms=",ready/1000.0," peak_ms=",peak/1000.0," tick=",game.current_tick," pause=",get_node("/root/Global").frame_advance)
		yield(sec(0.35), "timeout")
	get_tree().quit()
