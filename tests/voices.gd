# When each announcer line plays: the round intro and the endings. A burst bar filling up stays quiet.
var watcher
var said = {}

func _process(_delta):
	if main == null or not is_instance_valid(main):
		return
	if watcher == null or not is_instance_valid(watcher):
		for c in main.get_children():
			if c.get_script() != null and c.get_script().resource_path.ends_with("GearHUD/Watcher.gd"):
				watcher = c
		return
	for line in watcher._voices:
		if watcher._voices[line].playing and not said.has(line):
			said[line] = [main.get_node("HudLayer/HudLayer").has_node("GearRoundStart")]

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var look = OS.get_environment("GEAR_LOOK") == "1" and load("res://GearHUD/Art.gd").available()
	yield(sec(6.0), "timeout")
	var good = (said.has("duel_1") and said.has("lets_rock")) == look
	print("CHK intro ", said)
	game.p1.bursts_available = 0
	yield(turn("Wait", null, "Wait", null), "completed")
	yield(sec(0.4), "timeout")
	yield(sec(1.0), "timeout")
	said = {}
	game.p1.bursts_available = 1
	yield(turn("Wait", null, "Wait", null), "completed")
	yield(sec(0.4), "timeout")
	good = good and said.empty()
	print("CHK quiet when a burst fills ", said.empty())
	said = {}
	game.p2.hp = 1
	game.p1.hp -= 200  # or it would be a PERFECT
	yield(turn("GroundedPunch", null, "Wait", null), "completed")
	yield(sec(1.2), "timeout")
	print("CHK end of match ", said.keys(), " finished ", game.game_finished)
	good = good and game.game_finished and said.has("slash") == look
	# The other endings, straight from the function the game's own signal calls.
	var limit = game.time
	for n in [[1, 5, 0, 0, "double_ko"], [0, 0, 5, 5, "draw"], [0, 1, 50, 5, "time_up"], [1, 1, game.p1.MAX_HEALTH, 0, "perfect"]]:
		game.p1.hp = n[2]
		game.p2.hp = n[3]
		game.time = limit if n[0] == 1 else game.current_tick
		watcher._hush()
		said = {}
		watcher._on_game_won(0 if n[2] == n[3] else 1)
		yield(sec(0.15), "timeout")
		print("CHK ending ", n[4], " ", said.keys())
		good = good and said.keys() == ([n[4]] if look else [])
	# Leaving in the middle of an intro cuts the announcer off.
	yield(boot("Ninja", "Cowboy", {}), "completed")
	yield(sec(1.8), "timeout")
	yield(turn("Wait", null, "Wait", null), "completed")
	yield(sec(0.3), "timeout")
	var talking = watcher._voices.has("duel_1") and watcher._voices["duel_1"].playing
	print("CHK still talking after a quick first move ", talking)
	good = good and not talking
	print("CHK voices ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
