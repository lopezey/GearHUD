# The headings in Mod Options fold their settings away, and stay folded the next time.
func _shown(page):
	var out = 0
	for row in page.get_node("OptionList").get_children():
		out += int(row.visible)
	return out

func _click(section):
	var at = section._bar.get_global_rect().position + section._bar.rect_size * 0.5
	at = at * OS.window_size / Vector2(640, 360)
	var move = InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	Input.parse_input_event(move)
	yield(get_tree(), "idle_frame")
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
	yield(sec(0.2), "timeout")

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	main = get_node("/root/Main")
	look()
	var menu = main.get_node("ModOptions").menu
	var page = menu.menus["GearHUD"]
	var list = page.get_node("OptionList")
	menu.show()
	menu.show_menu(page)
	yield(sec(0.3), "timeout")
	var before = page.current_values.duplicate(true)
	var all = _shown(page)
	yield(shot("sections_open"), "completed")
	var good = all > 20 and not page.get_h_scrollbar().visible  # nothing too wide for the page
	# From the last one up, so that each is on screen when it is clicked.
	for key in ["hdr_hud", "hdr_moments", "hdr_look", "hdr_screens"]:
		var section = list.get_node_or_null(key)
		if section == null:
			continue  # no Look section without the Strive art
		page.ensure_control_visible(section)
		yield(sec(0.1), "timeout")
		var was = _shown(page)
		yield(_click(section), "completed")
		if not (section.folded() and _shown(page) < was):
			step("BAD  %s did not fold, at %s, window %s" % [key, section._bar.get_global_rect(), OS.window_size])
			good = false
	step("shown %d, folded %d" % [all, _shown(page)])
	page.scroll_vertical = 0
	yield(sec(0.2), "timeout")
	yield(shot("sections_folded"), "completed")
	yield(_click(list.get_node("hdr_hud")), "completed")
	yield(shot("sections_one"), "completed")
	good = good and list.get_node("lethal").visible and not list.get_node("ko").visible and not list.get_node("own_bars").visible
	yield(_click(list.get_node("hdr_hud")), "completed")
	# As after a restart: everything open, then what was saved.
	var saved = page.current_values["folded_sections"]
	step("saved %s" % saved)
	for row in list.get_children():
		if row.has_method("folded"):
			row._fold(false)
	good = good and _shown(page) == all and not list.get_node("own_bars").visible
	page.hide()
	page.show()
	good = good and list.get_node("hdr_hud").folded() and not list.get_node("lethal").visible
	var after = page.current_values.duplicate(true)
	before.erase("folded_sections")
	after.erase("folded_sections")
	good = good and before.hash() == after.hash()
	step("sections " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
