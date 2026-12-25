# What Quality Of Life draws for the game's own bars: its health sections are drawn on this
# HUD's own health bar and follow its setting, and pop-ups land clear of its sadness. Needs QOL.zip.
var good = true
var page

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func opt(key, value):
	page.set_option(key, value)
	page.refresh_values()

func run():
	yield(boot(), "completed")
	page = main.get_node("ModOptions").menu.menus["GearHUD"]
	opt("round_start", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 60}), "completed")
	yield(sec(1.5), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var lines = [main.get_node("HudLayer/HudLayer/HPD/P1LNS"), main.get_node("HudLayer/HudLayer/HPD/P2LNS")]
	var bars = [hud.get_node("P1/Health"), hud.get_node("P2/Health")]
	check("sections on our bars, not over them", lines[0].modulate.a == 0 and lines[1].modulate.a == 0 and bars[0]._sections == 6 and bars[1]._sections == 6)
	yield(shot("sections_full"), "completed")
	game.p1.hp = 700
	game.p2.hp = 250
	yield(sec(1.5), "timeout")
	yield(shot("sections_part"), "completed")
	var qol = main.get_node("ModOptions").menu.menus["QOL"]
	for on in [false, true]:
		qol.set_option("hp_divider", on)
		qol.refresh_values()
		yield(sec(0.6), "timeout")
		check("sections follow that mod's setting: %s" % on, bars[0]._sections == (6 if on else 0) and bars[1]._sections == (6 if on else 0))
	for style in [0, 1]:
		opt("popup_style", style)
		for side in [1, 2]:
			var label = main.get_node("%%P%dPortrait/P%dSDNSS" % [side, side])
			for kind in ["whiff", "super"]:
				var spot = hud.get_node("Popup%d" % side)
				hud.popup(side, kind, "", "SUPER" if kind == "super" else "", style)
				yield(sec(0.3), "timeout")
				var top = spot.get_node("Tag" if kind == "super" else "Word").get_global_rect().position.y
				check("%s clear of the sadness: %s under %s" % [kind, top, label.get_global_rect().end.y], top >= label.get_global_rect().end.y - 3)
				if side == 2 and kind == "super":
					yield(shot("notes_%d" % style), "completed")
				spot.clear()
	main.get_node("ModOptions").menu.menus["QOL"].set_option("sadness_on", false)
	main.get_node("ModOptions").menu.menus["QOL"].refresh_values()
	yield(sec(0.6), "timeout")
	check("back up without the sadness", hud.notes_y[1] == 0 and hud.notes_y[2] == 0)
	game.p1.visible_combo_count = 88
	yield(sec(0.6), "timeout")
	yield(shot("notes_stage"), "completed")
	step("other mods notes " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
