# The burst bar empty, filling up and full. Pictures only, plus which word shows.
func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 60}), "completed")
	yield(sec(2.8), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var good = true
	var look = OS.get_environment("GEAR_LOOK") == "1" and load("res://GearHUD/Art.gd").available()
	for n in [[0.0, 0], [0.3, 0], [0.8, 0], [0.0, 1]]:
		for f in [game.p1, game.p2]:
			f.burst_meter = int(f.MAX_BURST_METER * n[0])
			f.bursts_available = n[1]
		yield(sec(0.15), "timeout")
		if look:
			good = good and hud._burst_logos[1].visible == (n[1] > 0) and hud._burst_words[2].visible == (n[1] == 0)
		else:
			good = good and hud.get_node("BurstText1").visible == (n[1] > 0)
		yield(shot("burst_%d_%d" % [int(n[0] * 100), n[1]]), "completed")
	print("CHK burst bar ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
