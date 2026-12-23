# Run with Yellow and Primal. Both fighters have a 120-tick entrance.
var failed = false

func check(ok, message):
	if not ok:
		print("CHK FAIL ", message)
		failed = true

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	main = get_node("/root/Main")
	main._on_game_started(true)
	yield(sec(1.5), "timeout")
	var css = main.get_node("%CharacterSelect")
	for side in [1, 2]:
		var pick = OS.get_environment("GEAR_TEST_P%d" % side)
		if pick.empty():
			pick = "Yellow" if side == 1 else "Primal"
		for b in css.bttContainer.get_children():
			if css.getCharName(b.name) == pick:
				css._on_button_pressed(b)
				break
		for i in range(200):
			yield(sec(0.1), "timeout")
			if css.has_node("%TextureCapWarning") and css.get_node("%TextureCapWarning").visible:
				css._on_texture_cap_keep()  # the game asks about fighters with large textures
			if css.selected_characters[side] != null and not css.currentlyLoading and css.btt_disableTimer <= 0:
				break
		if css.selected_characters[side] == null:
			print("CHK FAIL selecting ", pick)
			get_tree().quit(1)
			return
		yield(sec(0.5), "timeout")
	check(not css.go_button.disabled, "Go disabled")
	css.go_button.emit_signal("pressed")
	yield(probe("live"), "completed")
	game = main.game
	check(game.is_waiting_on_player(), "entrance never completed")
	yield(turn("Wait", null, "Wait", null), "completed")
	yield(sec(0.5), "timeout")
	# Replay the recorded opening without letting the old game end playback.
	var rm = get_node("/root/ReplayManager")
	var data = game.match_data.duplicate(true)
	data["replay"] = true
	game.set_physics_process(false)
	rm.frames.finished = true
	rm.playback = true
	main._on_match_ready(data)
	yield(probe("replay"), "completed")
	check(main.game.current_tick > 119, "replay stuck at first decision")
	print("CHK entrance ", "FAIL" if failed else "PASS")
	get_tree().quit(1 if failed else 0)

func probe(mode):
	var root = main.get_node("HudLayer/HudLayer")
	var glob = get_node("/root/Global")
	var previous = 2
	for i in range(6):
		yield(sec(0.76), "timeout")
		var intro = root.get_node_or_null("GearRoundStart")
		var tick = main.game.current_tick
		print("CHK ", mode, " tick ", tick, " intro ", is_instance_valid(intro), " hold ", glob.frame_advance)
		if i < 2:
			check(tick > previous, mode + " entrance stopped")
			if mode == "live":
				check(is_instance_valid(intro) and intro.is_visible_in_tree(), "live entrance overlap")
			elif i == 1:  # only LET'S ROCK! there, already over
				check(not is_instance_valid(intro), "replay intro too long")
			check(not glob.frame_advance, mode + " entrance frozen")
			check(get_node("/root/ReplayManager").playback == (mode == "replay"), mode + " playback")
			previous = tick
		if i == 2 and mode == "live":
			check(main.get_node("%NeutralLabel").self_modulate.a == 0, mode + " status overlaps DUEL")
		if i == 0 or i == 2:
			yield(shot("entrance_" + mode + str(i)), "completed")
	check(main.get_node("%NeutralLabel").self_modulate.a == 1, mode + " status not restored")
	check(not glob.frame_advance and not root.has_node("GearRoundStart"), mode + " intro cleanup")
