# Some fighters hide the game's portrait, and the sadness label of Ranked Utilities or Quality Of
# Life hangs off it. Run it with one of those, or both.
var good = true

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func run():
	yield(boot(), "completed")
	main.get_node("ModOptions").menu.menus["GearHUD"].set_option("round_start", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 60}), "completed")
	yield(sec(1.0), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	for side in [1, 2]:
		var portrait = main.get_node("%%P%dPortrait" % side)
		var labels = []
		for part in ["P%dSadness", "P%dSDNSS"]:
			if portrait.has_node(part % side):
				labels.append(portrait.get_node(part % side))
		check("side %d has %d labels" % [side, labels.size()], not labels.empty())
		for way in ["see-through", "hidden"]:
			if way == "hidden":
				portrait.visible = false
			else:
				portrait.modulate.a = 0
			yield(sec(0.2), "timeout")
			for label in labels:
				var twin = hud.get_node("P%d" % side).find_node(label.name, true, false)
				check("%s %s shows" % [way, label.name], twin != null and twin.is_visible_in_tree() and twin.text == label.text and twin.modulate.a == 1 and twin.rect_global_position.distance_to(label.rect_global_position) < 0.1)
			yield(shot("portrait_%d_%s" % [side, way.replace("-", "_")]), "completed")
			portrait.visible = true
			portrait.modulate.a = 1
			yield(sec(0.2), "timeout")
			for label in labels:
				var twin = hud.get_node("P%d" % side).find_node(label.name, true, false)
				check("one %s when the portrait is back" % label.name, label.is_visible_in_tree() and (twin == null or not twin.is_visible_in_tree()))
	step("hidden portrait " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
