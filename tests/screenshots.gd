# 1920x1080 pictures for the store pages, from real moves. GEAR_LOOK=1 for the Strive look,
# GEAR_PART=1..4 so the parts can run side by side. The intro is in gallery.gd and the
# character select styles in select_gallery.gd.
func big(n):
	yield(VisualServer, "frame_post_draw")
	var img = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(OS.get_environment("HUD_SHOTS") + "/small_" + n + ".png")
	img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(OS.get_environment("HUD_SHOTS") + "/big_" + n + ".png")
	print("CHK took ", n)

func _set(key, val):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key, val)
	page.refresh_values()

func _hp(side, share):
	var f = game.get_player(side)
	f.hp = int(f.MAX_HEALTH * share)
	f.trail_hp = f.hp

func _fight(p1 = "Ninja", p2 = "Cowboy", gap = 20):
	if main != null:
		_set("round_start", false)  # the intro would still be up
	yield(boot(p1, p2, {"char_distance": gap, "starting_meter": "2.0"}), "completed")
	yield(sec(2.2), "timeout")

func _until(node, secs = 3.0):
	var end = OS.get_ticks_msec() + int(secs * 1000)
	while not node.visible and OS.get_ticks_msec() < end:
		yield(get_tree(), "idle_frame")

func run():
	var part = int(OS.get_environment("GEAR_PART"))
	if part == 4:
		yield(boot(), "completed")
	if part == 1:
		yield(_fight(), "completed")
		_set("counter_size", 1)
		yield(turn("GroundedPunch", null, "HSlash", null), "completed")
		yield(_until(game.get_child(0)), "completed")
		yield(sec(0.3), "timeout")
		yield(big("counter"), "completed")
		_set("counter_size", 0)
		yield(_fight(), "completed")
		var hud = main.get_node("HudLayer/HudLayer/GearHud")
		yield(turn("GroundedPunch", null, "HSlash", null), "completed")
		var end = OS.get_ticks_msec() + 3000
		while not (hud._small[1].visible or hud._small[2].visible) and OS.get_ticks_msec() < end:
			yield(get_tree(), "idle_frame")
		yield(sec(0.3), "timeout")
		yield(big("counter_side"), "completed")
		yield(sec(1.2), "timeout")
		_hp(1, 0.72)
		_hp(2, 0.41)
		game.p1.visible_combo_count = 18
		game.p1.combo_damage = 412
		yield(sec(0.5), "timeout")
		yield(big("combo"), "completed")
	elif part == 2:
		yield(_fight(), "completed")
		_hp(1, 0.68)
		game.p2.hp = 40
		game.p2.trail_hp = int(game.p2.MAX_HEALTH * 0.34)
		yield(turn("GroundedKick", null, "Wait", null), "completed")
		var t = 0
		while not game.game_finished and t < 180:
			t += 1
			yield(get_tree(), "physics_frame")
		yield(sec(0.4), "timeout")
		yield(big("ko"), "completed")
		yield(_fight(), "completed")
		game.p2.hp = 10
		game.p2.trail_hp = 10
		_hp(1, 0.55)
		main.p1_ghost_action = "GroundedPunch"
		main.start_ghost()
		yield(_until(main.get_node("HudLayer/HudLayer/GearHud/Lethal2"), 5.0), "completed")
		yield(big("lethal"), "completed")
	elif part == 4:
		_set("round_start", false)
		_set("counter_size", 2)
		yield(boot("Ninja", "Cowboy", {"char_distance": 50}), "completed")
		yield(turn("GroundedPunch", null, "VSlash", null), "completed")
		yield(sec(0.45), "timeout")
		yield(big("punish"), "completed")
		yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
		yield(turn("GroundedPunch", null, "VSlash", null), "completed")
		yield(turn("Wait", null, "HSlash", null), "completed")
		yield(sec(0.45), "timeout")
		yield(big("reversal"), "completed")
	else:
		while get_node_or_null("/root/Main") == null:
			yield(get_tree(), "idle_frame")
		yield(sec(2.5), "timeout")
		main = get_node("/root/Main")
		look()
		var win = main.get_node("ModOptions").menu
		win.show()
		win.show_menu(win.menus["GearHUD"])
		yield(sec(0.4), "timeout")
		yield(big("options"), "completed")
		win.hide()
		yield(_fight("Ninja", "Cowboy", 90), "completed")
		_set("super_position", 1)
		for side in [1, 2]:
			var f = game.get_player(side)
			f.supers_available = 2 * side
			f.super_meter = 40 * side
		game.p2.bursts_available = 0
		game.p2.burst_meter = int(game.p2.MAX_BURST_METER * 0.6)
		_hp(1, 0.83)
		_hp(2, 0.6)
		yield(sec(0.5), "timeout")
		yield(big("super"), "completed")
		_set("super_position", 0)
	print("CHK screenshots PASS")
	get_tree().quit()
