extends Node
# Shared helpers for test scripts. test_in_game.py puts this in front of each one.
var main
var game
func _ready():
	pause_mode = PAUSE_MODE_PROCESS
	run()
func _panel(n):
	if n.name == "GameSettingsPanelContainer":
		return n
	for c in n.get_children():
		var r = _panel(c)
		if r != null:
			return r
	return null
# GEAR_LOOK=1 runs any test in the Guilty Gear Strive text and art.
func look():
	if OS.get_environment("GEAR_LOOK") == "1" and ResourceLoader.exists("res://GearHUD/Art.gd") and load("res://GearHUD/Art.gd").available():
		var page = main.get_node("ModOptions").menu.menus["GearHUD"]
		for key in ["text_font", "hud_art"]:
			page.set_option(key, 1)
		page.refresh_values()
# Printed lines are lost when the game closes itself, so steps also go straight to disk.
func step(text):
	print("CHK ", text)
	var f = File.new()
	var path = OS.get_environment("HUD_SHOTS") + "/steps.txt"
	f.open(path, File.READ_WRITE if f.file_exists(path) else File.WRITE)
	f.seek_end()
	f.store_line(text)
	f.close()
func sec(t):
	return get_tree().create_timer(t)
func boot(p1="Ninja", p2="Cowboy", extra={}):
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2.0), "timeout")
	main = get_node("/root/Main")
	look()
	var gs = _panel(main).get_data()
	var data = {"singleplayer": true, "selected_characters": {1: {"name": p1}, 2: {"name": p2}}, "selected_styles": {1: null, 2: null}, "seed": 7}
	data.merge(gs)
	data.merge(extra, true)
	main.hide_main_menu(true)
	main._on_match_ready(data)
	yield(sec(1.5), "timeout")
	game = main.game
	print("DRIVE game ", game, " ", game.p1, " ", game.p2)
func shot(n):
	yield(VisualServer, "frame_post_draw")
	var img = get_viewport().get_texture().get_data()
	img.flip_y()
	img.save_png(OS.get_environment("HUD_SHOTS") + "/" + n + ".png")
	print("DRIVE shot ", n, " ", img.get_size())
func turn(a1, d1, a2, d2, e1={}, e2={}):
	var x1 = {"DI": {"x": 0, "y": 0}, "feint": false, "reverse": false, "prediction": -1}
	var x2 = x1.duplicate(true)
	x1.merge(e1, true)
	x2.merge(e2, true)
	var t = 0
	while not game.is_waiting_on_player() and t < 600:
		t += 1
		yield(get_tree(), "physics_frame")
	yield(sec(0.1), "timeout")
	game.p1.on_action_selected(a1, d1, x1)
	game.p2.on_action_selected(a2, d2, x2)
	yield(get_tree(), "physics_frame")
func key(sc):
	for p in [true, false]:
		var e = InputEventKey.new()
		e.scancode = sc
		e.pressed = p
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
