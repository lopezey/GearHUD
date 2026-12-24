# The KO delay setting: SLASH! waits, still plays to its end, and the replay waits for it.
# Without a delay nothing changes, and undoing during the wait cancels it.
var good = true

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func _set(key, val):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key, val)
	page.refresh_values()

# Knocks out player 2 and times what follows, in game steps (60 a second).
func knockout():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	game.p1.hp -= 200
	game.p2.hp = 1
	yield(turn("GroundedPunch", null, "Wait", null), "completed")
	for i in range(180):
		if game.game_finished:
			break
		yield(get_tree(), "physics_frame")

func timed():
	yield(knockout(), "completed")
	var first = game
	var ko = game.get_child(1)
	var out = {"won": game.game_finished, "shown": -1, "swept": -1, "replay": -1}
	for i in range(420):
		if not is_instance_valid(first) or main.game != first:
			out.replay = i
			break
		if out.shown < 0 and ko.visible and ko._active:
			out.shown = i
		if out.swept < 0 and ko.swept:
			out.swept = i
		yield(get_tree(), "physics_frame")
	return out

func run():
	yield(boot(), "completed")
	_set("round_start", false)
	var slider = main.get_node("ModOptions").menu.menus["GearHUD"].nodes["ko_delay"]
	check("off by default", float(slider.current_value) == 0.0)
	var plain = yield(timed(), "completed")
	step("no delay " + str(plain))
	check("no delay: right away", plain.won and plain.shown in [0, 1, 2])
	_set("ko_delay", 1.5)
	check("keeps part seconds", abs(float(slider.current_value) - 1.5) < 0.01)
	var late = yield(timed(), "completed")
	step("1.5 s " + str(late))
	check("SLASH! waits 1.5 s", abs(late.shown - plain.shown - 90) <= 4)
	check("plays to its end before the replay", late.swept > late.shown and late.replay > late.swept)
	check("replay waits as long", abs(late.replay - plain.replay - 90) <= 6)
	# Jumping back in the middle of the wait.
	_set("ko_delay", 3)
	yield(knockout(), "completed")
	yield(sec(0.5), "timeout")
	var watcher = null
	for node in get_tree().root.get_children() + main.get_children():
		if "_ko_next" in node:
			watcher = node
	if watcher == null:
		var todo = [get_tree().root]
		while not todo.empty() and watcher == null:
			var n = todo.pop_back()
			if "_ko_next" in n:
				watcher = n
			todo += n.get_children()
	check("still waiting", not watcher._ko_next.empty() and not game.get_child(1)._active)
	yield(shot("ko_waiting"), "completed")
	watcher._tick = game.current_tick + 100
	yield(get_tree(), "physics_frame")
	yield(get_tree(), "physics_frame")
	check("undo cancels it", watcher._ko_next.empty())
	# A new match during the wait.
	yield(knockout(), "completed")
	yield(boot(), "completed")
	yield(sec(2.5), "timeout")
	check("a new match starts clean", watcher._ko_next.empty() and not game.get_child(1)._active)
	# The setting on its page.
	var menu = main.get_node("ModOptions").menu
	menu.show()
	menu.show_menu(menu.menus["GearHUD"])
	yield(sec(0.3), "timeout")
	menu.menus["GearHUD"].ensure_control_visible(slider)
	yield(sec(0.2), "timeout")
	yield(shot("ko_delay_setting"), "completed")
	step("ko delay " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
