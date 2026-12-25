# The search box over the character list in Mod Options. Run with Yellow, Primal and Hacker.
func _shown(picker):
	var out = []
	for row in picker._rows.get_children():
		if row is CheckButton and row.visible:
			out.append(row.text.strip_edges())
	return out

func _type(picker, text):
	picker._search.text = ""
	picker._search.emit_signal("text_changed", "")
	picker._search.grab_focus()
	yield(get_tree(), "idle_frame")
	for c in text:
		var e = InputEventKey.new()
		e.unicode = ord(c)
		e.scancode = ord(c.to_upper())
		e.pressed = true
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(4), "timeout")
	main = get_node("/root/Main")
	var mo = main.get_node("ModOptions")
	var page = mo.menu.menus["GearHUD"]
	var picker = page.get_node("OptionList/own_bars_picker")
	mo.menu.show()
	mo.menu.show_menu(page)
	picker._toggle.pressed = true
	yield(sec(0.3), "timeout")
	var all = _shown(picker)
	print("CHK all ", all)
	var first = picker._rows.get_child(2).get_meta("character")
	yield(_type(picker, "YEL"), "completed")
	yield(sec(0.2), "timeout")
	var yellow = _shown(picker)
	print("CHK typed ", picker._search.text, " -> ", yellow)
	yield(shot("search"), "completed")
	for row in picker._rows.get_children():
		if row is CheckButton and row.visible:
			row.pressed = true
	yield(_type(picker, "hacker"), "completed")
	var other = _shown(picker)  # shown as H4CK3R
	print("CHK typed hacker -> ", other)
	yield(_type(picker, "zzzz"), "completed")
	yield(sec(0.2), "timeout")
	var none = _shown(picker).empty() and picker._empty.is_visible_in_tree()
	yield(shot("search_none"), "completed")
	yield(_type(picker, ""), "completed")
	var saved = picker.names(page.current_values.get("own_bars"))
	print("CHK none ", none, " back ", _shown(picker).size(), " saved ", saved)
	# Folding the list keeps the picks.
	yield(shot("list_open"), "completed")
	picker._toggle.pressed = false
	yield(sec(0.2), "timeout")
	yield(shot("list_folded"), "completed")
	var folded = not picker._rows.is_visible_in_tree() and picker._hint.text == "Show" and picker.names(page.current_values.get("own_bars")) == saved and picker._toggle.text.ends_with("(1)")
	picker._toggle.pressed = true
	yield(sec(0.2), "timeout")
	folded = folded and picker._rows.is_visible_in_tree() and picker._hint.text == "Hide"
	print("CHK folds and keeps picks ", folded)
	var good = folded and all.size() > 2 and yellow == ["Yellow"] and other == ["H4CK3R"] and none and _shown(picker) == all and saved == ["Yellow"]
	print("CHK search ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
