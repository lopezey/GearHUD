# Small and big counters: the size rule and its menu.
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
	var look = OS.get_environment("GEAR_LOOK") == "1" and art
	var got = yield(hit("GroundedPunch", "HSlash", "light"), "completed")
	check("jab is small %s" % [got], got == [true, false])
	check("voice only in the Strive look %s" % [said], said.has("counter") == look)
	check("no zoom in a live match %s" % closest, closest == 1.0)
	for mode in [[1, [false, true]], [2, [true, false]]]:
		_set("counter_size", mode[0])
		yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
		_find()
		got = yield(hit("GroundedPunch", "HSlash", "mode%d" % mode[0]), "completed")
		check("size menu %d %s" % [mode[0], got], got == mode[1])
	_set("counter_size", 0)
	# The rule itself, with the numbers the game would hand over.
	var f = game.p2
	var state = f.current_state()
	var real = state.get("hitbox")
	var before = real.damage
	for n in [[99, false], [100, true]]:
		real.damage = n[0]
		check("%d damage" % n[0], watcher._is_big(f, state) == n[1])
	real.damage = before
	print("CHK counter sizes ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
