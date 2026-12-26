# The damage number in the move preview, and health past the maximum, which gets bars of its own.
var good = true
var page

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func opt(key, value):
	page.set_option(key, value)
	page.refresh_values()

func preview(action):
	main.p1_ghost_action = action
	main.start_ghost()
	yield(sec(1.2), "timeout")

func run():
	yield(boot(), "completed")
	page = main.get_node("ModOptions").menu.menus["GearHUD"]
	opt("round_start", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var label = hud.get_node("HpText2")
	var bar = hud.get_node("P2/Health")
	var full = game.p2.MAX_HEALTH
	yield(preview("GroundedPunch"), "completed")
	var hurt = game.p2.hp - game.ghost_game.p2.hp
	check("the number is what the preview takes: %s of %s" % [label.text, hurt], hurt > 0 and label.text == "-%d" % (hurt * 10) and label.is_visible_in_tree())
	check("nothing on the side that is not hit", hud.get_node("HpText1").text == "")
	yield(shot("preview_damage"), "completed")
	get_node("/root/Global").show_health_count = true
	yield(sec(0.2), "timeout")
	check("next to the health count: " + label.text, label.text == "%d -%d" % [game.p2.hp * 10, hurt * 10])
	yield(shot("preview_damage_count"), "completed")
	opt("predicted_damage", false)
	yield(sec(0.2), "timeout")
	check("setting off", label.text == "%d / %d" % [game.p2.hp * 10, full * 10])
	get_node("/root/Global").show_health_count = false
	yield(sec(0.2), "timeout")
	check("setting off, no count", label.text == "")
	opt("predicted_damage", true)

	check("no second bar as usual", bar._over == 0.0)
	for want in [[2.0, 1.0], [1.6, 0.6], [1.0, 0.0], [0.5, 0.0], [2.5, 0.5], [3.0, 1.0]]:
		game.p2.hp = int(full * want[0])
		game.p2.trail_hp = game.p2.hp
		yield(sec(0.15), "timeout")
		check("%s bars leave %.2f on top" % [want[0], bar._over], abs(bar._over - want[1]) < 0.01 and (bar._value == 1.0) == (want[0] >= 1.0))
		yield(shot("bars_%d" % int(want[0] * 10)), "completed")
	# A hit that goes through the top bar into the one under it.
	game.p2.hp = full + 5
	game.p2.trail_hp = game.p2.hp
	yield(preview("GroundedPunch"), "completed")
	check("a hit through both bars %s %s" % [bar._over_after, bar._predicted], bar._over_after == 0.0 and bar._predicted < 1.0 and bar._predicted > 0.0)
	yield(shot("bars_through"), "completed")
	step("extra health " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
