# "Same as the base game": the super meter follows the game's own, frame by frame, through a real playback.
var hud
var base
var bad = 0
var worst = 0
var run_bad = 0
var seen = {true: 0, false: 0}
var flips = 0
var last = null
var watch = false

func _process(_delta):
	if not watch or not is_instance_valid(hud):
		return
	var top = hud.get_node("P1/Super").global_position.y < 80
	if last != null and top != last:
		flips += 1
	last = top
	seen[top] += 1
	if top != base.visible:
		bad += 1
		run_bad += 1
		worst = max(worst, run_bad)
	else:
		run_bad = 0

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 60, "starting_meter": "2.0"}), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("super_position", 2)
	page.refresh_values()
	hud = main.get_node("HudLayer/HudLayer/GearHud")
	base = main.get_node("%ActivePlayer")
	yield(sec(0.5), "timeout")
	watch = true
	for i in range(3):
		yield(turn("GroundedPunch", null, "Wait", null), "completed")
		yield(sec(0.3), "timeout")
	var live = seen.duplicate()
	yield(shot("like_game_match"), "completed")
	while not main.game.is_waiting_on_player():
		yield(get_tree(), "idle_frame")
	main.game.buffer_playback = true  # what the Playback button does
	var shown = false
	for i in range(900):
		yield(get_tree(), "idle_frame")
		if not shown and seen[false] > 15:
			shown = true
			yield(shot("like_game_replay"), "completed")
		if shown and not get_node("/root/ReplayManager").playback:
			break
	yield(sec(0.5), "timeout")
	print("CHK live ", live, " all ", seen, " flips ", flips, " frames unlike the game ", bad, " longest ", worst, " ends on top ", last)
	var good = live[false] == 0 and live[true] > 0 and shown and seen[false] > 15 and worst <= 2 and flips <= 2 and last == base.visible
	print("CHK like the base game ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
