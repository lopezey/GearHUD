# Exact numbers, LETHAL!, and the combo number behind the fighters. Run it alone, and with
# Quality Of Life, Ranked Utilities or Lethal Indicator.
var good = true
var page

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func opt(key, value):
	page.set_option(key, value)
	page.refresh_values()

func _exact(hud):
	return [hud.get_node("HpText2").text != "", hud._numbers[2].super.visible, hud._numbers[2].burst.visible]

func run():
	yield(boot(), "completed")
	var menus = main.get_node("ModOptions").menu.menus
	page = menus["GearHUD"]
	opt("round_start", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"}), "completed")
	yield(sec(1.0), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	game.p2.burst_meter = 760
	game.p2.bursts_available = 0
	yield(sec(0.3), "timeout")
	var qol = menus.has("QOL")
	var ranked = menus.has("RankedUtilities")
	check("numbers follow the other mods %s" % [_exact(hud)], _exact(hud) == [qol or ranked, qol, qol])
	check("the burst number", not qol or hud._numbers[2].burst.text == "760 / 1500")
	check("no setting of our own", not menus["GearHUD"].current_values.has("exact_numbers"))
	var own = get_node("/root/Global")
	own.show_health_count = true
	yield(sec(0.2), "timeout")
	check("the game's health count %s" % [_exact(hud)], _exact(hud) == [true, qol, qol])
	own.show_health_count = false
	game.p2.bursts_available = 1
	yield(sec(0.2), "timeout")
	check("no burst number once it is ready", not hud._numbers[2].burst.visible)

	# The number keeps its place on screen, whatever the camera does.
	var stage = game.get_node("GearCombo")
	game.p1.visible_combo_count = 45
	yield(sec(0.6), "timeout")
	check("combo is under the fighters", stage.z_index < 0 and stage.get_child(0).is_visible_in_tree() and stage.get_parent() == game)
	for zoom in [Vector2.ONE, Vector2(0.7, 0.7)]:
		game.camera.zoom = zoom
		yield(VisualServer, "frame_post_draw")
		var at = get_viewport().canvas_transform * stage.global_transform
		check("still at zoom %s" % zoom.x, at.origin.distance_to(hud.rect_position) < 0.1 and abs(at.x.x - 1.0) < 0.01)
	game.camera.zoom = Vector2.ONE
	yield(shot("combo_behind"), "completed")
	game.p1.visible_combo_count = 0

	game.p2.hp = 10
	main.p1_ghost_action = "GroundedPunch"
	main.start_ghost()
	for i in range(300):
		yield(get_tree(), "idle_frame")
		if hud._lethal[2].visible or hud._icons[2].visible:
			break
	var theirs = main.find_node("P2LethalIndicator", true, false) != null
	var seen = [false, false]
	for i in range(40):
		yield(get_tree(), "idle_frame")
		seen[0] = seen[0] or hud._lethal[2].visible
		seen[1] = seen[1] or hud._icons[2].visible
	check("lethal %s" % [seen], seen == [not theirs, theirs])
	yield(shot("lethal_bar"), "completed")
	# With their mod there is a choice, and theirs is the pick to begin with.
	check("a choice only with their mod", page.nodes.has("lethal_from") == theirs)
	if theirs:
		opt("lethal_from", 0)
		yield(sec(0.4), "timeout")
		check("ours instead", hud._lethal[2].visible and not hud._icons[2].visible)
		yield(shot("lethal_ours"), "completed")
		opt("lethal_from", 1)
		yield(sec(0.4), "timeout")
		check("theirs again", not hud._lethal[2].visible)
	opt("lethal", false)
	yield(sec(0.2), "timeout")
	check("lethal off", not hud._lethal[2].visible and not hud._icons[2].visible)
	game.p2.hp = 1000
	yield(turn("Wait", null, "Wait", null), "completed")
	main.game.undo()
	yield(sec(1.0), "timeout")
	var pairs = 0
	for child in main.game.get_children():
		pairs += int(child.name.begins_with("GearCombo") or child.name.begins_with("@GearCombo"))
	check("one pair after an undo", pairs == 1)
	step("exact and lethal " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
