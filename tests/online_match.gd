# Half of a real networked match: online_match.py starts two copies and compares them.
var net
var me = OS.get_environment("GEAR_NET")
func _wait(label, method, arg = null, secs = 20.0):
	step("waiting: " + label)
	yield(get_tree(), "idle_frame")  # always pause once, so callers have something to yield on
	var end = OS.get_ticks_msec() + int(secs * 1000)
	while not call(method, arg):
		if OS.get_ticks_msec() > end:
			print("CHK FAIL ", me, " timed out: ", label)
			get_tree().quit(1)
			yield(sec(99), "timeout")
		yield(get_tree(), "idle_frame")
func _two(_a): return net.players.size() == 2
func _synced(_a): return net.ids_synced
func _picking(_a): return main.get_node("%CharacterSelect").is_visible_in_tree()
func _locked(_a): return not main.get_node("%CharacterSelect").network_match_data.empty()
func _playing(_a): return is_instance_valid(main.game) and main.game.game_started and not main.game.singleplayer
func _my_turn(_a): return game.game_finished or (game.is_waiting_on_player() and not net.commit_sent and main.get_node("%%P%dActionButtons" % net.player_id).active and net.can_open_action_buttons and net.action_inputs[net.player_id]["action"] == null)
func _moved(tick): return game.current_tick > tick or game.game_finished
func _state():
	var out = [game.current_tick]
	for side in [1, 2]:
		var f = game.get_player(side)
		var at = f.get_pos()
		out.append([f.hp, at.x, at.y, f.current_state().name, f.super_meter, f.burst_meter])
	return str(out)
func _log_turn(line, first):
	var f = File.new()
	var path = OS.get_environment("HUD_SHOTS") + "/turns.txt"
	f.open(path, File.WRITE if first else File.READ_WRITE)
	f.seek_end()
	f.store_line(line)
	f.close()
# Walk in, then keep attacking, by pressing the real move buttons and Lock In.
func _play_turn(i):
	var f = game.get_player(net.player_id)
	var panel = main.get_node("%%P%dActionButtons" % net.player_id)
	var near = abs(f.get_pos().x - f.opponent.get_pos().x) < 60
	var want = ["GroundedPunch", "HSlash", "Grab"] if near and (i + net.player_id) % 3 != 0 else ["DashForward"]
	for m in want:
		for b in panel.buttons:
			if is_instance_valid(b) and b.get("action_name") == m and b.visible and not b.disabled:
				b.set_pressed(true)
				b.on_toggled(true)
				yield(sec(0.1), "timeout")
				panel._on_submit_pressed()
				return
	yield(sec(0.1), "timeout")
	panel._on_submit_pressed()
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3.0), "timeout")
	main = get_node("/root/Main")
	net = get_node("/root/Network")
	look()
	if me == "host":
		net.host_game_direct("HostPlayer", OS.get_environment("GEAR_PORT"))
	else:
		yield(sec(1.5), "timeout")
		net.join_game_direct("127.0.0.1", OS.get_environment("GEAR_PORT"), "JoinPlayer")
	yield(_wait("connect", "_two"), "completed")
	if me == "host":
		yield(sec(1.0), "timeout")
		step("assigning")
		net.assign_players()
	yield(_wait("sides", "_synced"), "completed")
	if me == "host":
		net.begin_game()
	yield(_wait("character select", "_picking"), "completed")
	yield(sec(1.0), "timeout")
	yield(shot("select"), "completed")
	net.select_character({"name": "Ninja" if net.player_id == 1 else "Cowboy"})
	yield(_wait("both picked", "_locked"), "completed")
	# The host's Go button reaches the other side through Steam, which tests do not have.
	yield(sec(0.5), "timeout")
	main.get_node("%CharacterSelect").buffer_go = true
	yield(_wait("match start", "_playing"), "completed")
	game = main.game
	var hud = main.get_node_or_null("HudLayer/HudLayer/GearHud")
	# Only one side delays its KO, and so starts its replay later than the other.
	if me == "host" and hud != null:
		var page = main.get_node("ModOptions").menu.menus["GearHUD"]
		page.set_option("ko_delay", 2)
		page.refresh_values()
	print("CHK connected as player ", net.player_id)
	# Same head start on both sides, so the match reaches a KO in a few turns.
	for side in [1, 2]:
		game.get_player(side).hp = 450
	for i in range(40):
		yield(_wait("turn %d" % i, "_my_turn"), "completed")
		if game.game_finished:
			break
		if i == 0:
			yield(sec(1.0), "timeout")
			yield(shot("versus"), "completed")
		_log_turn("%d %s" % [i, _state()], i == 0)
		# The two may never land a hit, so both copies knock player 2 out on the same turn.
		if i == 12:
			game.get_player(2).hp = 0
		var tick = game.current_tick
		yield(_play_turn(i), "completed")
		yield(_wait("turn %d result" % i, "_moved", tick), "completed")
		yield(sec(0.15), "timeout")
	print("CHK finished=", game.game_finished, " ", _state())
	if hud != null:
		print("CHK names ", hud.get_node("Name1").text, " ", hud.get_node("Name2").text, " shown=", hud.visible)
	yield(shot("online"), "completed")
	# Long enough for both replays to begin.
	var ended = OS.get_ticks_msec()
	while main.game == game and OS.get_ticks_msec() - ended < 7000:
		yield(get_tree(), "idle_frame")
	print("CHK finished, replay began after ", (OS.get_ticks_msec() - ended) / 1000.0, " s")
	yield(sec(max(0.5, 7.0 - (OS.get_ticks_msec() - ended) / 1000.0)), "timeout")
	print("CHK online done")
	get_tree().quit()
