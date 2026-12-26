# SLASH! with the Impact Frame mod, which blacks out the last hit. Run it with that mod.
var good = true

func check(what, ok):
	step("%s %s" % ["ok  " if ok else "BAD ", what])
	good = good and ok

func _overlay():
	if is_instance_valid(game):
		for child in game.get_children():
			if child.get_script() != null and child.get_script().resource_path.ends_with("FinalSlashOverlay.gd"):
				return child
	return null

func _set_theirs(values):
	var options = get_node("/root/ModLoader/ImpactFrame/Options")
	for key in values:
		options.values[key] = values[key]

func knockout(name):
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	game.p1.hp -= 200
	game.p2.hp = 1
	yield(turn("GroundedPunch", null, "Wait", null), "completed")
	var first = game
	var ko = game.get_child(1)
	var out = {"black": -1, "lifted": -1, "word": -1, "swept": -1, "replay": -1, "both": 0}
	for i in range(700):
		if not is_instance_valid(first) or main.game != first:
			out.replay = i
			break
		var over = _overlay()
		if over != null and is_instance_valid(over.impact_root):
			if out.black < 0:
				out.black = i
				yield(shot("impact_%s_1" % name), "completed")
		elif out.black >= 0 and out.lifted < 0:
			out.lifted = i
		if ko.visible and ko._active:
			if out.word < 0:
				out.word = i
			out.both += int(out.lifted < 0)
			if i == out.word + 40:
				yield(shot("impact_%s_2" % name), "completed")
		if out.swept < 0 and ko.swept:
			out.swept = i
		yield(get_tree(), "physics_frame")
	step("%s %s" % [name, out])
	return out

func run():
	yield(boot(), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("round_start", false)
	page.refresh_values()
	var plain = yield(knockout("plain"), "completed")
	check("SLASH! follows the black", plain.black >= 0 and plain.word >= plain.lifted and plain.word - plain.lifted <= 5 and plain.both == 0)
	check("it plays out before the replay", plain.swept > plain.word and plain.replay > plain.swept)
	_set_theirs({"effect_delay_ticks": 30})
	var late = yield(knockout("late"), "completed")
	check("their delay too", late.word >= late.lifted and late.both == 0 and late.swept > late.word and late.replay > late.swept)
	_set_theirs({"effect_delay_ticks": 0, "hold_until_match_end": true})
	var held = yield(knockout("held"), "completed")
	check("over the black when it stays", held.word >= 0 and held.swept > held.word and held.replay > held.swept and held.both > 30)
	step("impact frame " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
