# Health-bar names on full, part-drained and nearly empty bars.
func run():
	yield(sec(2.0), "timeout")
	yield(boot("Ninja", "Cowboy"), "completed")
	yield(sec(4.0), "timeout")
	for step in [[1.0, 1.0], [0.88, 0.85], [0.2, 0.6]]:
		for side in [1, 2]:
			var f = main.game.get_player(side)
			f.hp = int(f.MAX_HEALTH * step[side - 1])
			f.trail_hp = f.hp
		yield(sec(1.2), "timeout")
		yield(shot("name_%d" % int(step[0] * 100)), "completed")
	print("CHK names done")
	get_tree().quit()
