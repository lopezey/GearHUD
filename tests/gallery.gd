# Run with python tests/test_in_game.py tests/gallery.gd
# Capture the live intro at its three settled poses, before the exit fades.
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	main = get_node("/root/Main")
	yield(sec(2), "timeout")
	look()
	var data = {"singleplayer": true, "selected_characters": {1: {"name":"Ninja"}, 2: {"name":"Cowboy"}}, "selected_styles": {1:null, 2:null}, "seed": 7}
	data.merge(_panel(main).get_data())
	data["prediction_enabled"] = false
	data["char_distance"] = 90
	main.hide_main_menu(true)
	main._on_match_ready(data)
	var path = OS.get_environment("HUD_SHOTS") + "/"
	var poses = [[0.9,"versus","01_versus"],[3.31,"duel","02_duel"],[4.75,"rock","03_lets_rock"]]
	for frame in range(900):
		yield(VisualServer, "frame_post_draw")
		var intro = main.get_node_or_null("HudLayer/HudLayer/GearRoundStart")
		if intro == null or intro._elapsed < poses[0][0]:
			continue
		var pose = poses.pop_front()
		var img = get_viewport().get_texture().get_data()
		img.flip_y()
		var err = img.save_png(path + pose[1] + ".png")
		img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
		if err != OK or img.save_png(path + pose[2] + ".png") != OK:
			break
		print("CHK captured ", pose[1], " at ", intro._elapsed)
		if poses.empty():
			get_tree().quit()
			return
	print("CHK FAIL gallery capture")
	get_tree().quit(1)
