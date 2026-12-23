# SLASH! in both looks (GEAR_LOOK=1 for Strive), at the moments compared with the real thing. Slowed down, since
# all of it happens within a fifth of a second.
var clock = 0.0

func _process(delta):
	clock += delta

func run():
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("round_start", false)
	page.refresh_values()
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	var good = true
	for winner in [1]:
		var ko = game.get_child(1)
		Engine.time_scale = 0.05
		clock = 0.0
		ko.play(winner, "SLASH!", "PLAYER %d WIN" % winner)
		for stop in [0.01, 0.075, 0.09, 0.107, 0.124, 0.14, 0.157, 0.19, 0.5, 1.81, 1.835, 1.853]:
			Engine.time_scale = 0.05 if stop != 0.5 and stop != 1.81 else 1.0
			if stop == 1.81:
				while clock < 1.7:
					yield(get_tree(), "idle_frame")
				Engine.time_scale = 0.05
			while clock < stop:
				yield(get_tree(), "idle_frame")
			yield(shot("slash_%d_%03d" % [winner, int(stop * 1000)]), "completed")
			if stop == 0.5:
				good = good and ko._slash.visible and not ko._lines[0].visible and ko._word.transform == Transform2D(0, ko.SLASH_CENTER) and not ko.swept
		Engine.time_scale = 1.0
		yield(sec(0.2), "timeout")
		good = good and ko.swept and not ko._slash.visible and not ko._word.visible and not ko._paint.visible
	print("CHK slash settles ", good)
	# The other endings must come back to their own layout.
	var ko = game.get_child(1)
	ko.play(1, "PERFECT", "PLAYER 1 WIN")
	yield(sec(0.5), "timeout")
	good = good and not ko._slash.visible and ko._lines[0].visible and ko._base.material == null and ko._halves[1].visible and ko._paint.position == ko.CENTER
	print("CHK perfect after slash ", good)
	ko.play(1, "TIME'S UP", "PLAYER 1 WIN")
	yield(sec(0.3), "timeout")
	good = good and not ko._slash.visible and not ko._word.visible
	print("CHK time after slash ", good)
	print("CHK slash look ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
