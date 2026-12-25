# PUNISH! and REVERSAL!, from real moves: when they show, when they must not, and that each
# switch works. GEAR_PART picks half of the checks, so two copies can share the work.
var good = true
var seen = []
var _on = [false, false]

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func _set(key, val):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key, val)
	page.refresh_values()

# Everything called out from here on, as "punish2" (kind, side).
func _process(_delta):
	if not is_instance_valid(game) or main.game != game:
		return
	var hud = main.get_node_or_null("HudLayer/HudLayer/GearHud")
	if hud == null:
		return
	for side in [1, 2]:
		var p = hud.get_node("Popup%d" % side)
		if p.visible and not "%s%d" % [p._kind, side] in seen:
			seen.append("%s%d" % [p._kind, side])
		if hud._small[side].visible and not "small%d" % side in seen:
			seen.append("small%d" % side)
	if game.get_child(0).visible and not "big" in seen:
		seen.append("big")

func fight(distance, p1, p2, turns):
	yield(boot("Ninja", "Cowboy", {"char_distance": distance}), "completed")
	seen = []
	for i in range(turns):
		yield(turn(p1[i], null, p2[i], null), "completed")
	yield(sec(0.45), "timeout")
	step("%s vs %s: %s" % [p1, p2, seen])

func run():
	yield(boot(), "completed")
	_set("round_start", false)
	_set("counter_size", 2)
	if OS.get_environment("GEAR_PART") != "2":
		# The punch misses and Cowboy's slower slash lands on its recovery.
		yield(fight(50, ["GroundedPunch"], ["VSlash"], 1), "completed")
		check("punish on a whiffed punch", "punish2" in seen and not "small2" in seen and not "big" in seen)
		yield(shot("punish"), "completed")
		_set("punish", false)
		yield(fight(50, ["GroundedPunch"], ["VSlash"], 1), "completed")
		check("switched off: the game's counter shows", not "punish2" in seen and "small2" in seen)
		_set("punish", true)
		_set("counter_size", 1)
		yield(fight(50, ["GroundedPunch"], ["VSlash"], 1), "completed")
		check("a big counter stays", "big" in seen and not "punish2" in seen)
	else:
		# Hit before the slash came out: a counter, not a punish. Then an attack straight away.
		yield(fight(20, ["GroundedPunch", "Wait"], ["VSlash", "HSlash"], 2), "completed")
		check("hit in startup is a counter", "small1" in seen and not "punish1" in seen)
		check("reversal", "reversal2" in seen and not "reversal1" in seen)
		yield(shot("reversal"), "completed")
		yield(fight(20, ["GroundedPunch", "Wait"], ["VSlash", "Wait"], 2), "completed")
		check("waiting is no reversal", not "reversal2" in seen)
		_set("reversal", false)
		yield(fight(20, ["GroundedPunch", "Wait"], ["VSlash", "HSlash"], 2), "completed")
		check("reversal switched off", not "reversal2" in seen)
		_set("reversal", true)
		yield(fight(150, ["GroundedPunch"], ["HSlash"], 1), "completed")
		check("nobody hit: neither", not "punish1" in seen and not "punish2" in seen and not "reversal1" in seen and not "reversal2" in seen)
	step("punish reversal " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
