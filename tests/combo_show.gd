# The "Show combo counter" menu: each choice, live and in a replay, with the HUD on and off.
var hold = false

func _process(_delta):
	if game == null or not is_instance_valid(game):
		return
	game.p1.visible_combo_count = 7
	get_node("/root/ReplayManager").playback = hold  # a live match keeps switching it off

func _visible():
	var hud = main.get_node("HudLayer/HudLayer/GearHud/Combo1")
	var loose = main.get_node("%HudLayer").get_node_or_null("GearLooseCombo")
	return int(hud.is_visible_in_tree()) + int(loose != null and loose.is_visible_in_tree() and loose.get_child(0).visible)

func run():
	yield(boot(), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	var good = page.current_values.get("combo_show") == 0
	# How many counters show: [live HUD on, live HUD off, replay HUD on, replay HUD off]
	var want = [[1, 0, 1, 0], [1, 0, 1, 1], [0, 0, 1, 1]]
	for mode in range(3):
		page.set_option("combo_show", mode)
		page.refresh_values()
		var got = []
		for replay in [false, true]:
			hold = replay
			for hidden in [false, true]:
				if get_node("/root/Global").ui_hidden != hidden:
					yield(key(KEY_F1), "completed")
				yield(sec(0.4), "timeout")
				got.append(_visible())
				if mode == 2:
					yield(shot("combo_show_%d%d" % [int(replay), int(hidden)]), "completed")
		if get_node("/root/Global").ui_hidden:
			yield(key(KEY_F1), "completed")
		good = good and got == want[mode]
		print("CHK mode ", mode, " ", got)
	var mo = main.get_node("ModOptions")
	mo.menu.show()
	mo.menu.show_menu(page)
	yield(sec(0.3), "timeout")
	page.scroll_vertical = 9999
	yield(sec(0.3), "timeout")
	yield(shot("combo_show_menu"), "completed")
	print("CHK combo show ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
