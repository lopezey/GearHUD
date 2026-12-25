# Turning our character select off must leave the game's own exactly as it was without us,
# whichever way it is turned off. GEAR_CASE: inside, menu, again, resize, wide, wheel, twice, picked,
# and never: ours stays off, to see what another mod changes by itself.
var css
var page
var good = true

func set_on(on, style = 0):
	page.set_option("character_select", on)
	page.set_option("character_select_style", style)
	page.refresh_values()
	yield(sec(0.6), "timeout")

func measure(n = css, out = {}):
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree():
			out[str(css.get_path_to(c))] = [c.get_global_rect(), c.rect_scale, c.modulate, c.self_modulate, c.mouse_filter]
		if c is CanvasItem or c is Node:
			measure(c, out)
	return out

func open():
	main._on_game_started(true)
	yield(sec(1.5), "timeout")
	if OS.get_environment("GEAR_CASE") == "picked":
		for i in range(2):
			css._on_button_pressed(css.buttons[i])
			yield(sec(1.2), "timeout")

func leave():
	css.quit()  # loads the main scene again
	yield(sec(2.5), "timeout")
	fetch()

func fetch():
	main = get_node("/root/Main")
	css = main.get_node("%CharacterSelect")
	page = main.get_node("ModOptions").menu.menus["GearHUD"]

func compare(what, want):
	var got = measure()
	var bad = []
	for k in want:
		if not got.has(k):
			bad.append(k + " gone")
		elif not got[k][0].position.distance_to(want[k][0].position) < 1.5 or not got[k][0].size.distance_to(want[k][0].size) < 1.5 or str(got[k].slice(1, 4)) != str(want[k].slice(1, 4)):
			bad.append("%s %s, vanilla %s" % [k, got[k], want[k]])
	for k in got:
		if not want.has(k):
			bad.append(k + " extra")
	step("%s %s: %d of %d differ" % ["ok   " if bad.empty() else "BAD  ", what, bad.size(), want.size()])
	for line in bad.slice(0, 11) if not bad.empty() else []:
		step("     " + line.substr(0, 260))
	good = good and bad.empty()

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	fetch()
	var case = OS.get_environment("GEAR_CASE")
	var small = OS.window_size
	var wide = Vector2(small.x, small.x / 2.39).round()
	if case == "wide":
		OS.window_size = wide
	yield(set_on(false), "completed")
	yield(open(), "completed")
	if case == "resize":
		OS.window_size = wide
		yield(sec(0.5), "timeout")
	var want = measure()
	yield(shot("restore_%s_want" % case), "completed")
	if case == "resize":
		OS.window_size = small
	yield(leave(), "completed")
	yield(set_on(case != "never", 1 if case == "wheel" else 0), "completed")
	yield(open(), "completed")
	match case:
		"menu":
			yield(leave(), "completed")
			yield(set_on(false), "completed")
			yield(open(), "completed")
		"again":
			yield(leave(), "completed")
			yield(open(), "completed")
			yield(set_on(false), "completed")
		"resize":
			OS.window_size = wide
			yield(sec(0.6), "timeout")
			yield(set_on(false), "completed")
		"twice":
			for i in range(2):
				yield(set_on(false), "completed")
				yield(set_on(true, 2), "completed")
			yield(set_on(false), "completed")
		_:
			yield(set_on(false), "completed")
	yield(shot("restore_%s_got" % case), "completed")
	step("window %s screen %s" % [OS.window_size, css.rect_size])
	compare(case, want)
	step("select restore " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
