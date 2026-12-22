# Tries to break the mod: rapid restarts, font switches, every moment at once, HUD
# toggles, odd names and values. Then checks that nothing piled up.
func _count():
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0]

func _match(p1, p2):
	var data = {"singleplayer": true, "selected_characters": {1: {"name": p1}, 2: {"name": p2}}, "selected_styles": {1: null, 2: null}, "seed": 7}
	data.merge(_panel(main).get_data())
	main._on_match_ready(data)

func _all(hud, values, n):
	values["text_font"] = n % 2
	values["hud_art"] = n / 2 % 2
	values["combo_style"] = n % 3
	values["ko"] = n % 7 != 0
	var ko = game.get_child(1)
	var words = ["SLASH!", "PERFECT", "DRAW", "TIME'S UP", "", "A VERY LONG WORD INDEED"]
	ko.strive = n % 2 == 1
	ko.art = n / 2 % 2 == 1
	ko.play(n % 3, words[n % 6], "PLAYER 1 WIN" if n % 4 else "")
	game.get_child(0).play(n % 2 + 1)
	if n % 5 == 0:
		ko.stop()
	game.p1.visible_combo_count = [0, 2, 9, 10, 35, 99, 100, 999, 12345][n % 9]
	game.p2.visible_combo_count = [100, 0, 7, 50][n % 4]
	hud.get_node("Popup1").play("super", ["A", "", "THE LONGEST SUPER NAME ANYONE EVER WROTE", "日本語"][n % 4], "SUPER")
	hud.show_side(n % 2 + 1, n % 3 != 0)

func run():
	yield(boot("Ninja", "Cowboy"), "completed")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var values = main.get_node("ModOptions").menu.menus["GearHUD"].current_values
	var keep = values.duplicate()
	var before = null
	# The first round also fills the art cache, so later rounds are compared with it.
	for round_no in range(4):
		for n in range(60):
			_all(hud, values, n)
			yield(get_tree(), "idle_frame")
		# Restart mid-animation, some before the last match finished loading.
		for pair in [["Wizard", "Robot"], ["Ninja", "Ninja"], ["Mutant", "Cowboy"], ["Ninja", "Cowboy"]]:
			_match(pair[0], pair[1])
			yield(get_tree(), "idle_frame")
			if pair[0] != "Wizard":
				yield(sec(0.7), "timeout")
				game = main.game
				_all(hud, values, 3)
				yield(get_tree(), "idle_frame")
		for k in keep:
			values[k] = keep[k]
		_match("Ninja", "Cowboy")
		yield(sec(2.5), "timeout")
		game = main.game
		hud.show_side(1, true)
		hud.show_side(2, true)
		var now = _count()
		print("CHK round ", round_no, " nodes/orphans/objects/texture_mb ", now)
		if round_no == 2:
			before = now
	var after = _count()
	print("CHK stress ", "PASS" if after[0] - before[0] < 40 and after[1] <= before[1] and after[3] - before[3] < 2.0 else "FAIL")
	# Names: empty, very long, other scripts.
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(0.5), "timeout")
	for text in ["", "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWW", "日本語 Ñandú", "%s %d [b]"]:
		hud.get_node("Name1").text = text
		hud._fit_name(1)
		yield(get_tree(), "idle_frame")
	print("CHK names ok")
	get_tree().quit()
