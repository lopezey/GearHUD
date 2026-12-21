# These flags are exercised synchronously in the Steam-disabled sandbox.
var failed = false
var adapter
var glob

func check(ok, label):
	if not ok:
		print("CHK FAIL ", label)
		failed = true

func start_intro():
	adapter._intro_for = null
	adapter._pending_start = true
	adapter._update_intro(game, true, false)

func run():
	yield(boot(), "completed")
	for child in main.get_children():
		if child.has_method("_update_intro"):
			adapter = child
	glob = get_node("/root/Global")
	var rm = get_node("/root/ReplayManager")
	var net = get_node("/root/Network")
	var lobby = get_node("/root/SteamLobby")
	check(not glob.frame_advance, "live pause")
	seed(4321)
	var expected = randi()
	seed(4321)
	game.get_child(0)._shake(1.0)
	game.get_child(1)._shake(1.0)
	check(randi() == expected, "shake changed gameplay RNG")
	rm.playback = true
	rm.frames[1] = {}
	rm.frames[2] = {}
	start_intro()
	check(not glob.frame_advance, "empty replay")
	rm.frames[1][game.current_tick + 1] = {}
	for flag in [[game,"singleplayer",false], [game,"started_multiplayer",true], [game,"spectating",true], [net,"multiplayer_active",true], [net,"relay_spectating",true], [lobby,"SPECTATING",true], [rm,"resimulating",true]]:
		var old = flag[0].get(flag[1])
		flag[0].set(flag[1], flag[2])
		start_intro()
		check(not glob.frame_advance and not adapter._intro_hold, flag[1])
		flag[0].set(flag[1], old)
	glob.frame_advance = true
	start_intro()
	adapter._stop_intro()
	check(glob.frame_advance, "manual pause lost")
	glob.frame_advance = false
	start_intro()
	check(glob.frame_advance and adapter._intro_hold, "missing offline hold")
	glob.frame_advance = false
	adapter._update_intro(game, false, false)
	check(not glob.frame_advance and not adapter._intro_hold, "manual resume blocked")
	start_intro()
	adapter._update_intro(game, false, true)
	check(not glob.frame_advance, "seek left pause active")
	rm.playback = false
	print("CHK compatibility ", "FAIL" if failed else "PASS")
	get_tree().quit(1 if failed else 0)
