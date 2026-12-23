# Tries to break what 1.2 added: damaged settings, fighters without health, restarts and menu
# switches while everything new is on. Then checks nothing piled up, and what it costs per frame.
var hold = false

func _process(_delta):
	if hold and main != null and is_instance_valid(main.game):
		get_node("/root/ReplayManager").playback = true

func _set(page, values):
	for key in values:
		page.set_option(key, values[key])
	page.refresh_values()

func _median(secs):
	var all = []
	var last = OS.get_ticks_usec()
	var end = OS.get_ticks_msec() + int(secs * 1000)
	while OS.get_ticks_msec() < end:
		yield(get_tree(), "idle_frame")
		var now = OS.get_ticks_usec()
		all.append(now - last)
		last = now
	all.sort()
	return all[all.size() / 2]

func run():
	yield(boot(), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	var adapter
	for child in main.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://GearHUD/Adapter.gd":
			adapter = child
	for bad in ["", "not json", "{}", "[1, null, [\"x\"]]", "[\"Ninja\"", "[\"Cowboy\"]", "[]"]:
		_set(page, {"own_bars": bad})
		page.get_node("OptionList/own_bars_picker").fill()
		yield(sec(0.45), "timeout")
	step("damaged settings ok")
	for value in [0, -5, null, 999999]:
		if value != null:
			game.p1.hp = value
		main.start_ghost()
		yield(sec(0.1), "timeout")
		if is_instance_valid(game.ghost_game):
			game.ghost_game.get_player(1).hp = 0
			game.ghost_game.get_player(2).hp = -999
		yield(sec(0.1), "timeout")
		main.stop_ghost()
	game.p1.hp = game.p1.MAX_HEALTH
	step("odd health ok")
	var counts = []
	for turn in range(5):
		for i in range(12):
			_set(page, {"combo_show": i % 3, "super_position": i % 2, "lethal": i % 4 != 0, "restore_fighter_hud": i % 5 == 0, "own_bars": "[\"Cowboy\"]" if i % 6 == 0 else "[]"})
			game.p1.visible_combo_count = i
			hold = i % 2 == 0
			if i % 3 == 0:
				yield(key(KEY_F1), "completed")
			yield(get_tree(), "idle_frame")
		if get_node("/root/Global").ui_hidden:
			yield(key(KEY_F1), "completed")
		hold = false
		get_node("/root/ReplayManager").playback = false
		adapter.set_enabled(false)
		yield(get_tree(), "idle_frame")
		adapter.set_enabled(true)
		yield(boot(), "completed")
		counts.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	step("switching and restarting ok %s" % [counts])
	var extras = main.get_node("%ActivePlayerInfoContainer")
	_set(page, {"super_position": 0, "combo_show": 0, "lethal": true, "own_bars": "[]", "restore_fighter_hud": false})
	yield(sec(0.3), "timeout")
	var home = extras.margin_top
	print("CHK extras back at ", home)
	Engine.target_fps = 0
	OS.vsync_enabled = false
	var off = []
	var on = []
	for i in range(4):
		_set(page, {"super_position": 0, "combo_show": 0, "lethal": false})
		yield(sec(0.2), "timeout")
		off.append(yield(_median(1.5), "completed"))
		_set(page, {"super_position": 1, "combo_show": 2, "lethal": true})
		yield(sec(0.2), "timeout")
		on.append(yield(_median(1.5), "completed"))
	print("CHK frame us with 1.2 options off ", off, " on ", on)
	var good = home == -287 and counts[4][0] - counts[1][0] <= 5 and counts[4][1] <= counts[1][1]
	step("new features " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
