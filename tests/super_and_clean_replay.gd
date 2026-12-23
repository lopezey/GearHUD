# The super meter under the health bar, and the combo counter kept in a replay with the HUD off.
var hold = false

# The live match keeps switching playback off again.
func _process(_delta):
	if hold:
		get_node("/root/ReplayManager").playback = true
		game.p1.visible_combo_count = 7

func _set(page, key, value):
	page.set_option(key, value)
	page.refresh_values()

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"}), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var sup = hud.get_node("P1/Super")
	var bottom = sup.global_position.y
	_set(page, "super_position", 1)
	yield(sec(0.4), "timeout")
	yield(turn("GroundedPunch", null, "Wait", null), "completed")
	yield(sec(1.2), "timeout")
	for side in [1, 2]:
		game.get_player(side).visible_combo_count = 12
		for name in ["SadnessLabel"]:
			main.get_node("%P" + str(side) + name).visible = true
	yield(sec(0.3), "timeout")
	yield(shot("super_top"), "completed")
	var good = sup.global_position.y < 80 and bottom > 200
	print("CHK meter bottom ", bottom, " top ", sup.global_position.y)
	_set(page, "super_position", 0)
	yield(sec(0.4), "timeout")
	good = good and abs(sup.global_position.y - bottom) <= 1 and sup.size.x == 170
	_set(page, "combo_show", 1)
	var rm = get_node("/root/ReplayManager")
	game.p1.combo_count = 7
	game.p1.visible_combo_count = 7
	yield(key(KEY_F1), "completed")
	yield(sec(0.3), "timeout")
	var layer = main.get_node("%HudLayer")
	print("CHK hidden ", get_node("/root/Global").ui_hidden, " in a live match shows=", layer.has_node("GearLooseCombo"))
	good = good and get_node("/root/Global").ui_hidden and not layer.has_node("GearLooseCombo")
	hold = true
	yield(sec(0.6), "timeout")
	print("CHK state playback ", rm.playback, " combo ", game.p1.visible_combo_count, " same game ", game == main.game)
	var loose = layer.get_node_or_null("GearLooseCombo")
	good = good and loose != null and loose.is_visible_in_tree() and loose.get_child(0).visible and not hud.is_visible_in_tree()
	print("CHK in a replay shows=", loose != null and loose.get_child(0).visible)
	yield(shot("clean_replay"), "completed")
	hold = false
	rm.playback = false
	yield(key(KEY_F1), "completed")
	yield(sec(0.3), "timeout")
	good = good and loose != null and not loose.visible and hud.is_visible_in_tree()
	print("CHK position and clean replay ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
