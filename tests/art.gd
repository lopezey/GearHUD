# Every full-screen word, the intro and the combo counter. Run with GEAR_FONT and GEAR_ART
# set to 0 (game, the default) or 1 (Guilty Gear Strive). GEAR_LIGHT=1 puts a pale backdrop in.
var font = int(OS.get_environment("GEAR_FONT"))
var art = int(OS.get_environment("GEAR_ART"))

func _set(key, val):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key, val)
	page.refresh_values()

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2.0), "timeout")
	main = get_node("/root/Main")
	if ResourceLoader.exists("res://GearHUD/Art.gd") and load("res://GearHUD/Art.gd").available():  # the settings only exist with the art
		_set("text_font", font)
		_set("hud_art", art)
	_set("counter_size", 1)  # the full-screen one
	if OS.get_environment("GEAR_LIGHT") == "1":
		var back = ColorRect.new()
		back.color = Color("8794a3")
		back.rect_size = Vector2(640, 360)
		main.get_node("BGLayer").add_child(back)
	var tag = "art%d%d_" % [font, art]
	var state = boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"})
	var root = main.get_node("HudLayer/HudLayer")
	for pose in [[0.9, "versus"], [3.7, "duel"], [5.16, "zap"], [5.5, "rock"]]:
		while not root.has_node("GearRoundStart") or root.get_node("GearRoundStart")._elapsed < pose[0]:
			yield(get_tree(), "idle_frame")
		yield(shot(tag + pose[1]), "completed")
	if state.is_valid(true):
		yield(state, "completed")
	yield(sec(0.6), "timeout")
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(0.3), "timeout")
	print("CHK counter=", game.get_child(0).visible, " strive=", game.get_child(0).strive)
	yield(shot(tag + "counter"), "completed")
	yield(turn("NunChukLight", null, "Wait", null), "completed")
	yield(sec(0.4), "timeout")
	yield(shot(tag + "combo2"), "completed")
	for n in [17, 99]:
		game.p1.visible_combo_count = n
		yield(sec(0.3), "timeout")
		yield(shot(tag + "combo%d" % n), "completed")
	if ResourceLoader.exists("res://GearHUD/Art.gd") and load("res://GearHUD/Art.gd").available():
		_set("combo_words", false)
		game.p1.visible_combo_count = 17
		yield(sec(0.3), "timeout")
		yield(shot(tag + "combo17_plain"), "completed")
		_set("combo_words", true)
	game.p1.visible_combo_count = 0
	yield(sec(0.2), "timeout")
	yield(shot(tag + "beat"), "completed")
	yield(sec(1.2), "timeout")
	var ko = game.get_child(1)
	for k in [[1, "SLASH!", "PLAYER 1 WIN"], [2, "PERFECT", "PLAYER 2 WIN"], [0, "DRAW", "DOUBLE K.O."], [1, "TIME'S UP", "PLAYER 1 WIN"]]:
		ko.strive = font == 1
		ko.art = art == 1
		ko.play(k[0], k[1], k[2])
		yield(sec(0.6), "timeout")
		print("CHK ko ", ko.word_text, " / ", ko.tag_text, " shown=", ko.visible and ko.frame.is_visible_in_tree())
		yield(shot(tag + "ko_" + k[1].to_lower().replace("'", "").replace("!", "").replace(" ", "_")), "completed")
	ko.stop()
	get_tree().quit()
