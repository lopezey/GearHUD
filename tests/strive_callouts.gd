# In the Strive look PUNISH has its tall gold P and REVERSAL is pale and behind the fighters, with
# the combo numbers on or off. In the game look neither changes. Run it in both (GEAR_LOOK=1).
var good = true

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func run():
	yield(boot(), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("round_start", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 60}), "completed")
	yield(sec(1), "timeout")
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(1.2), "timeout")
	var strive = OS.get_environment("GEAR_LOOK") == "1"
	var back = CanvasLayer.new()  # a bright stage, to see dark paint on
	back.layer = -1
	var tone = ColorRect.new()
	tone.color = Color("a98fa0")
	tone.rect_size = Vector2(3000, 2000)
	back.add_child(tone)
	main.add_child(back)
	main.get_node("BGLayer").layer = -120
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var stage = main.game.get_node("GearCombo")
	for show in [0, 2]:  # always, and replays only
		page.set_option("combo_show", show)
		page.refresh_values()
		for side in [1, 2]:
			var popup = hud.get_node("Popup%d" % side)
			var other = hud.get_node("Popup%d" % (3 - side))
			popup.clear()
			other.clear()
			hud.popup(side, "reversal")
			hud.popup(3 - side, "punish")
			yield(sec(0.35), "timeout")
			var pale = stage._faded[side - 1]
			var other_pale = stage._faded[2 - side]
			check("reversal %d, combos %d" % [side, show], pale.is_visible_in_tree() == strive and popup.get_node("Word").visible != strive and not other_pale.visible)
			check("it is behind the fighters", stage.z_index < 0)
			check("punish says %s%s" % [other._initial.text if strive else "", other.get_node("Word").text], other.get_node("Word").text == ("UNISH" if strive else "PUNISH!"))
			yield(shot("callouts_%d_%d" % [show, side]), "completed")
			popup.clear()
			yield(get_tree(), "idle_frame")
			yield(get_tree(), "idle_frame")
			check("gone when cleared", not pale.visible)
			hud.popup(side, "super", "", "")
			hud.popup(3 - side, "super", "", "")
			yield(sec(0.2), "timeout")
			check("the next one is whole", popup.get_node("Word").text == "SUPER!" and (other._initial == null or not other._initial.visible))
	for k in [["super", "SPEAR OF DESTINY", "LV.2 SUPER"], ["super", "", ""], ["burst", "", ""], ["parry", "", ""], ["whiff", "", ""], ["cancel", "", ""]]:
		for side in [1, 2]:
			hud.get_node("Popup%d" % side).clear()
			hud.popup(side, k[0], k[1], k[2])
		yield(sec(0.35), "timeout")
		var brush = hud.get_node("Popup1")._brush
		check("banner behind %s" % k[0], (brush != null and brush.visible) == strive and (not strive or brush.modulate.a < 0.5))
		yield(shot("banner_%s%s" % [k[0], "_two" if k[2] != "" else ""]), "completed")
	for side in [1, 2]:
		hud.get_node("Popup%d" % side).clear()
		hud.small_counter(side, 1.0)
	yield(sec(0.5), "timeout")
	check("counter", hud._small[1].visible and hud._small[1]._brush.visible == strive)
	yield(shot("callouts_counter"), "completed")
	step("strive callouts " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
