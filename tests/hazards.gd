# A match that is still being set up, or a modded fighter, can lack a state or an opponent.
# This build of the game closes without a message when a script calls a method on nothing,
# so reaching the end is the check.
func run():
	yield(boot(), "completed")
	var watcher
	for child in main.get_children():
		if child.has_method("_whiffed"):
			watcher = child
	step("booted")
	for side in [1, 2]:
		var f = game.get_player(side)
		var other = f.opponent
		f.opponent = null
		watcher._watch(side, f)
		f.opponent = other
		step("no opponent ok %d" % side)
		var state = f.state_machine.state
		f.state_machine.state = null
		watcher._watch(side, f)
		step("watched")
		watcher._on_super_started(0, side)
		f.state_machine.state = state
		step("no state ok %d" % side)
	step("hazards PASS")
	get_tree().quit()
