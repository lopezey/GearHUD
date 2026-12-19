# Tests the Gear HUD Mod Options page: defaults, screenshot, dimmed counter flash,
# and turning each toggle off stops its effect from showing.
func _mo():
	return main.get_node("ModOptions")

func _page():
	return _mo().menu.menus["GearHUD"]

func _popup_kind(side):
	var p = main.get_node("HudLayer/HudLayer/GearHud/Popup" + str(side))
	return p._kind if p.visible else "-"

func _set(key, val):
	_page().set_option(key, val)
	_page().refresh_values()

func _counter_color():
	var lbl = game.get_child(0).get_node("Word/Upper")
	return lbl.get_color("font_color")

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2.0), "timeout")
	main = get_node("/root/Main")

	var page = _page()
	var vals = page.current_values
	print("CHK defaults | counter=", vals.get("counter"), " flash=", vals.get("counter_flash"),
		" ko=", vals.get("ko"), " super=", vals.get("super"), " burst=", vals.get("burst"),
		" parry=", vals.get("parry"), " cancel=", vals.get("cancel"), " whiff=", vals.get("whiff"))

	# Show the Gear HUD page inside Mod Options and capture it.
	var win = _mo().menu
	win.show()
	win.show_menu(page)
	yield(sec(0.3), "timeout")
	yield(shot("options"), "completed")
	win.hide()

	# COUNTER! off: should not show on a counter hit.
	_set("counter", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"}), "completed")
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(0.15), "timeout")
	print("CHK counter_off | counter=", game.get_child(0).visible)

	# COUNTER! on at 40% flash brightness: should show dimmed, outline intact.
	_set("counter", true)
	_set("counter_flash", 40)
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"}), "completed")
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(0.15), "timeout")
	var col = _counter_color()
	print("CHK counter_dim40 | counter=", game.get_child(0).visible,
		" font_r=%.3f font_a=%.3f" % [col.r, col.a])
	yield(shot("counter_dim"), "completed")

	# PARRY off -> signal produces no popup; PARRY on -> shows parry popup.
	_set("parry", false)
	game.p1.emit_signal("parried")
	yield(sec(0.05), "timeout")
	print("CHK parry_off | popup1=", _popup_kind(1))
	_set("parry", true)
	game.p1.emit_signal("parried")
	yield(sec(0.05), "timeout")
	print("CHK parry_on | popup1=", _popup_kind(1))

	# WHIFF off -> whiff produces no popup.
	_set("whiff", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 150}), "completed")
	yield(turn("GroundedPunch", null, "Wait", null), "completed")
	yield(sec(0.35), "timeout")
	print("CHK whiff_off | popup1=", _popup_kind(1))

	# FREE CANCEL off -> feint produces no popup; FREE CANCEL on -> shows cancel popup.
	_set("cancel", false)
	yield(boot("Ninja", "Cowboy", {"char_distance": 150}), "completed")
	yield(turn("GroundedPunch", null, "Wait", null, {"feint": true}), "completed")
	yield(sec(0.1), "timeout")
	print("CHK cancel_off | popup1=", _popup_kind(1))
	_set("cancel", true)
	yield(turn("GroundedPunch", null, "Wait", null, {"feint": true}), "completed")
	yield(sec(0.1), "timeout")
	print("CHK cancel_on | popup1=", _popup_kind(1))

	get_tree().quit()
