# Real mouse wheel over the flash slider: the page scrolls and the value stays.
func wheel(at, button, times):
	var scaled = at * OS.window_size / get_viewport().size
	var move = InputEventMouseMotion.new()
	move.position = scaled
	move.global_position = scaled
	Input.parse_input_event(move)
	yield(get_tree(), "idle_frame")
	for i in range(times):
		for down in [true, false]:
			var e = InputEventMouseButton.new()
			e.position = scaled
			e.global_position = scaled
			e.button_index = button
			e.pressed = down
			Input.parse_input_event(e)
			yield(get_tree(), "idle_frame")

func run():
	yield(boot("Ninja", "Cowboy", {}), "completed")
	var win = main.get_node("ModOptions").menu
	var page = win.menus["GearHUD"]
	win.show()
	win.show_menu(page)
	yield(sec(0.3), "timeout")
	var option = page.find_node("counter_flash", true, false)
	var box = page if page is ScrollContainer else option.get_parent()
	while not box is ScrollContainer:
		box = box.get_parent()
	page.set_option("counter_flash", 50)
	page.refresh_values()
	box.ensure_control_visible(option)
	yield(sec(0.1), "timeout")
	var start = box.scroll_vertical + 40
	var good = true
	for part in [option.slider, option.spinbox, option.label]:
		for way in [BUTTON_WHEEL_DOWN, BUTTON_WHEEL_UP]:
			box.scroll_vertical = start
			yield(sec(0.1), "timeout")
			var from = box.scroll_vertical
			yield(wheel(part.get_global_rect().get_center(), way, 1), "completed")
			yield(sec(0.1), "timeout")
			var ok = option.slider.value == 50 and page.current_values["counter_flash"] == 50 and box.scroll_vertical != from
			print("CHK ", "ok   " if ok else "FAIL ", part.get_class(), " value ", option.slider.value, " page ", from, " -> ", box.scroll_vertical)
			good = good and ok
	option.slider.value = 30
	good = good and page.current_values["counter_flash"] == 30
	print("CHK slider wheel ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
