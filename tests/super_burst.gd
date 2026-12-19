# Tests Super and Burst callouts (real moves + toggles off).
func _page():
	return main.get_node("ModOptions").menu.menus["GearHUD"]

func _set(key, val):
	_page().set_option(key, val)
	_page().refresh_values()

func _popup(side):
	return main.get_node("HudLayer/HudLayer/GearHud/Popup" + str(side))

func run():
	# 1. Super on: Cowboy 1000 Cuts -> super popup with move name and LV.3 SUPER tag.
	yield(boot("Ninja", "Cowboy", {"char_distance": 60, "starting_meter": "3.0"}), "completed")
	yield(turn("Wait", null, "1000Cuts", null), "completed")
	yield(sec(0.2), "timeout")
	var p2 = _popup(2)
	print("CHK super_on | visible=", p2.visible, " kind=", p2._kind,
		" word=", p2.get_node("Word").text, " tag=", p2.get_node("Tag").text)
	yield(shot("super"), "completed")

	# 2. Super off -> no popup.
	_set("super", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 60, "starting_meter": "3.0"}), "completed")
	yield(turn("Wait", null, "1000Cuts", null), "completed")
	yield(sec(0.2), "timeout")
	p2 = _popup(2)
	print("CHK super_off | visible=", p2.visible)

	# 3. Burst on -> BURST! popup.
	yield(boot("Ninja", "Cowboy", {"char_distance": 24, "starting_meter": "2.0"}), "completed")
	yield(turn("GroundedPunch", null, "Burst", null), "completed")
	yield(sec(0.2), "timeout")
	p2 = _popup(2)
	print("CHK burst_on | visible=", p2.visible, " kind=", p2._kind, " word=", p2.get_node("Word").text)
	yield(shot("burst"), "completed")

	# 4. Burst off -> no popup.
	_set("burst", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 24, "starting_meter": "2.0"}), "completed")
	yield(turn("GroundedPunch", null, "Burst", null), "completed")
	yield(sec(0.2), "timeout")
	p2 = _popup(2)
	print("CHK burst_off | visible=", p2.visible)

	get_tree().quit()
