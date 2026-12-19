# Full tour: counter, combo, undo, F1/F2, whiff. Run it after every change.
func c(t):
	var h = main.get_node("HudLayer/HudLayer/GearHud")
	for side in [1, 2]:
		var bar = h.get_node("P%d/Super" % side)
		var fills_right = (bar.global_transform.x.x > 0) == bar.from_left
		assert(fills_right == (side == 1))
	print("CHK ", t, " | hud=", h.is_visible_in_tree(), " hp2=%.3f red=%.3f" % [h.get_node("P2/Health")._value, h.get_node("P2/Health")._lost],
		" combo=", h.get_node("Combo1").visible, " counter=", game.get_child(0).visible, " popup=", h.get_node("Popup1")._kind if h.get_node("Popup1").visible else "-",
		" super_y=", h.get_node("P1/Super").position.y)
func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"}), "completed"); c("start: all false")
	yield(turn("GroundedPunch", null, "HSlash", null), "completed"); yield(sec(0.15), "timeout"); c("counter=True"); yield(shot("counter"), "completed")
	yield(turn("NunChukLight", null, "Wait", null), "completed"); yield(sec(0.2), "timeout"); c("combo=True red=1"); yield(shot("combo"), "completed")
	game.undo(); yield(sec(1.5), "timeout"); game = main.game; c("undo: combo=False counter=False red=1")
	yield(key(KEY_F2), "completed"); c("F2: hud=False"); yield(key(KEY_F2), "completed")
	yield(key(KEY_F1), "completed"); yield(sec(0.1), "timeout"); c("F1: hud=False"); yield(key(KEY_F1), "completed")
	yield(boot("Ninja", "Cowboy", {"char_distance": 150}), "completed")
	yield(turn("GroundedPunch", null, "Wait", null), "completed"); yield(sec(0.35), "timeout"); c("popup=whiff"); yield(shot("whiff"), "completed")
	get_tree().quit()
