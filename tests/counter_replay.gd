# A counter hit in a replay: the camera zoom, and the voice menu.
var watcher
var hud
var good = true
var closest = 1.0
var said = {}

func _process(_delta):
	if game != null and is_instance_valid(game):
		closest = min(closest, game.camera.zoom.x)
	if watcher != null and is_instance_valid(watcher):
		for line in watcher.get("_voices"):
			if watcher._voices[line].playing:
				said[line] = true

func _set(key, val):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key, val)
	page.refresh_values()

func check(what, ok):
	good = good and ok
	print("CHK ", "ok   " if ok else "FAIL ", what)

func _find():
	hud = main.get_node("HudLayer/HudLayer/GearHud")
	for c in main.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("GearHUD/Watcher.gd"):
			watcher = c

# Returns [small shown, big shown]
func hit(p1_move, p2_move, name):
	closest = 1.0
	said = {}
	yield(turn(p1_move, null, p2_move, null), "completed")
	var got = [false, false]
	for i in range(50):
		yield(get_tree(), "idle_frame")
		var small = hud._small[1].visible or hud._small[2].visible
		if (small and not got[0]) or (game.get_child(0).visible and not got[1]):
			got = [got[0] or small, got[1] or game.get_child(0).visible]
			yield(sec(0.12), "timeout")
			yield(shot("counter_" + name), "completed")
	return got

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	_find()
	var art = load("res://GearHUD/Art.gd").available()
	_set("round_start", false)
	_set("counter_size", 1)
	if art:
		_set("voice", 2)
	yield(hit("GroundedPunch", "HSlash", "live"), "completed")
	check("no zoom or voice in a live match %s %s" % [closest, said], closest == 1.0 and not said.has("counter"))
	for i in range(3):  # so the replay does not end on the hit itself
		yield(turn("Wait", null, "Wait", null), "completed")
	while not game.is_waiting_on_player():
		yield(get_tree(), "idle_frame")
	closest = 1.0
	said = {}
	game.buffer_playback = true  # what the Playback button does
	var shown = false
	for i in range(700):
		yield(get_tree(), "idle_frame")
		game = main.game
		if not shown and closest < 0.85:
			shown = true
			yield(shot("counter_zoom"), "completed")
		if shown and not get_node("/root/ReplayManager").playback:
			break
	check("zooms in a replay %s" % closest, closest < 0.85)
	check("replays only voice %s" % [said], said.has("counter") == art)
	yield(sec(1.5), "timeout")
	check("zoom goes back %s" % main.game.camera.zoom, main.game.camera.zoom == Vector2.ONE)
	if art:
		for v in [[1, true], [2, main.get_node("/root/ReplayManager").playback], [3, false]]:
			_set("voice", v[0])
			watcher._hush()
			watcher._say("counter")
			check("voice menu %d" % v[0], (watcher._voices.has("counter") and watcher._voices["counter"].playing) == v[1])
	print("CHK counter replay ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
