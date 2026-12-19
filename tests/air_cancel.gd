# Exercise the HUD independently of fighter state.
func run():
	yield(sec(2.0), "timeout")
	yield(boot("Ninja", "Cowboy"), "completed")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	yield(shot("live_options"), "completed")
	for child in main.get_children():
		if child.get_script() == load("res://GearHUD/Adapter.gd"):
			child.set_process(false)
	var p1 = hud.get_node("P1/Icons")
	var p2 = hud.get_node("P2/Icons")
	p1.show_counts(1, 2, 1, 3, -1.0)
	p2.show_counts(2, 4, 12, 15, -1.0)
	yield(shot("spent_options"), "completed")
	p1.show_counts(5, 8, 0, 0, 0.5)
	p2.show_counts(0, 2, 0, 0, 1.0)
	yield(shot("gauge_options"), "completed")
	p1.show_counts(0, 0, 0, 0, -1.0)
	p2.show_counts(1, 1, 4, 4, -1.0)
	yield(shot("limits_options"), "completed")
	get_tree().quit()
