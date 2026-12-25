# Tests tucked health bar + name on bar + online username strip + burst notch +
# Classic combo and Strive combo at 2 hits, 99 hits, and 99 Beat finish.
func _hud():
	return main.get_node("HudLayer/HudLayer/GearHud")

func _page():
	return main.get_node("ModOptions").menu.menus["GearHUD"]

func _set(key, val):
	_page().set_option(key, val)
	_page().refresh_values()

func run():
	# 1. Singleplayer: character name sits directly on the health bar, burst notch = 0.75.
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var h = _hud()
	print("CHK sp_names | n1=", h.get_node("Name1").text, " y1=", h.get_node("Name1").rect_position.y,
		" has_strip=", h.get_node("P1").has_node("NameStrip"), " notch=", h.get_node("P1/Burst").notch)

	# 2. Online-style match with user_data -> online player names appear directly on the health bar.
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0", "user_data": {"p1": "lopezey", "p2": "Skyraft"}}), "completed")
	h = _hud()
	print("CHK online_names | n1=", h.get_node("Name1").text, " n2=", h.get_node("Name2").text)

	# Land a 2-hit combo and capture Classic style.
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(0.15), "timeout")
	yield(turn("NunChukLight", null, "Wait", null), "completed")
	yield(sec(0.25), "timeout")
	print("CHK combo_classic | vis=", game.get_node("GearCombo").get_child(0).visible, " style=", game.get_node("GearCombo").get_child(0)._style)
	yield(shot("online_classic_combo"), "completed")

	# Switch Mod Options to Strive combo style -> capture 2 hits!
	_set("combo_style", 1)
	yield(sec(0.28), "timeout")
	print("CHK combo_strive_2 | vis=", game.get_node("GearCombo").get_child(0).visible, " style=", game.get_node("GearCombo").get_child(0)._style)
	yield(shot("strive_combo_2"), "completed")

	# Preview 99 hits in Strive style!
	game.p1.visible_combo_count = 99
	yield(sec(0.28), "timeout")
	print("CHK combo_strive_99 | hits=", game.get_node("GearCombo").get_child(0)._hits, " bars=", game.get_node("GearCombo").get_child(0)._vis_bars.size())
	yield(shot("strive_combo_99"), "completed")

	# Drop combo to trigger Strive "Beat" finish stamp!
	game.p1.visible_combo_count = 0
	yield(sec(0.15), "timeout")
	yield(shot("strive_combo_99_beat"), "completed")

	get_tree().quit()
