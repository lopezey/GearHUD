# Every pop-up beside small and large combo numbers, on both sides. GEAR_STYLE = combo style.
func run():
	yield(boot("Cowboy", "Cowboy", {"char_distance": 120}), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("combo_style", int(OS.get_environment("GEAR_STYLE")))
	page.refresh_values()
	yield(sec(2.8), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var bad = 0
	for hits in [0, 2, 17, 48]:
		for f in [game.p1, game.p2]:
			f.visible_combo_count = hits
			f.combo_damage = hits * 40
		for kind in ["counter", "super", "burst", "parry", "punish", "reversal", "whiff", "cancel"]:
			yield(sec(0.02), "timeout")
			for side in [1, 2]:
				hud.clear_small_counter(side)
				hud.get_node("Popup%d" % side).clear()
				if kind == "counter":
					hud.small_counter(side, 1.0)
				else:
					hud.popup(side, kind, "SPEAR OF DESTINY" if kind == "super" else "", "LV.2 SUPER" if kind == "super" else "", 0)
			yield(sec(0.3), "timeout")
			yield(shot("pop_%02d_%s" % [hits, kind]), "completed")
	print("CHK popups done")
	get_tree().quit()
