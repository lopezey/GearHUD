# LETHAL! shows when the turn preview really kills, and not when the fighter is left with 1 HP.
func _ghost():
	return main.game.ghost_game if is_instance_valid(main.game) and is_instance_valid(main.game.ghost_game) else null

# The preview loops, so look at every frame for a while.
func _seen(seconds):
	var shown = false
	var dead = false
	var wrong = false
	var alive = 0
	var t = 0.0
	while t < seconds:
		yield(get_tree(), "idle_frame")
		t += get_process_delta_time()
		var ghost = _ghost()
		if ghost == null:
			continue
		var on = main.get_node("HudLayer/HudLayer/GearHud/Lethal2").visible
		# The label is one frame behind the preview when it starts over.
		alive = alive + 1 if ghost.get_player(2).hp > 0 else 0
		wrong = wrong or (on and alive > 2)
		dead = dead or ghost.get_player(2).hp <= 0
		if on and not shown:
			shown = true
			yield(shot("lethal"), "completed")
	return [shown, dead, wrong]

func _predict(hp):
	game.p2.hp = hp
	game.p2.trail_hp = hp
	main.p1_ghost_action = "GroundedPunch"
	main.start_ghost()
	return _seen(4.0)

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	while not game.is_waiting_on_player():
		yield(get_tree(), "physics_frame")
	yield(sec(0.5), "timeout")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	var full = yield(_predict(game.p2.MAX_HEALTH), "completed")
	print("CHK full health ", full)
	var low = yield(_predict(10), "completed")
	print("CHK 10 HP ", low)
	page.set_option("lethal", false)
	page.refresh_values()
	var off = yield(_predict(10), "completed")
	print("CHK switched off ", off)
	page.set_option("lethal", true)
	page.refresh_values()
	# Survive on exactly 1: hold the preview's fighter there, as an armoured fighter would be.
	game.p2.hp = 500
	main.start_ghost()
	yield(sec(0.3), "timeout")
	var one = true
	for i in range(60):
		if _ghost() != null:
			_ghost().get_player(2).hp = 1
		yield(get_tree(), "idle_frame")
		if _ghost() != null and _ghost().get_player(2).hp == 1:
			one = one and not main.get_node("HudLayer/HudLayer/GearHud/Lethal2").visible
	print("CHK 1 HP left stays quiet ", one)
	var good = not full[0] and low[0] and low[1] and not low[2] and off[1] and not off[0] and one
	print("CHK lethal ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
