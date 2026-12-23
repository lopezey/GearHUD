# Run with Yellow and Primal, with and without YourOnlySelect.zip. Set
# GEAR_TEST_P1/P2 to try another pair. Read the sandbox's saved framing.
var failed = false

func check(ok, message):
	if not ok:
		print("CHK FAIL ", message)
		failed = true

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(3), "timeout")
	main = get_node("/root/Main")
	main._on_game_started(true)
	yield(sec(1.5), "timeout")
	var css = main.get_node("%CharacterSelect")
	var yos = css.has_method("_cc_framing")
	var file = File.new()
	var framing = 0
	if file.open("user://modoptions/YourOnlySelect.json", File.READ) == OK:
		framing = int(parse_json(file.get_as_text()).get("portrait_framing", 0))
		file.close()
	if yos:
		check(css._cc_framing() == framing, "Your Only Select framing")
	var tag = "portraits_" + ("on_" if yos else "off_") + ("legacy" if framing else "fit")
	for side in [1, 2]:
		var pick = OS.get_environment("GEAR_TEST_P%d" % side)
		if pick.empty():
			pick = "Yellow" if side == 1 else "Primal"
		tag += "_" + pick
		for b in css.bttContainer.get_children():
			if css.getCharName(b.name) == pick:
				css._on_button_pressed(b)
				break
		for i in range(200):
			yield(sec(0.1), "timeout")
			if css.has_node("%TextureCapWarning") and css.get_node("%TextureCapWarning").visible:
				css._on_texture_cap_keep()  # the game asks about fighters with large textures
			if css.selected_characters[side] != null and not css.currentlyLoading and css.btt_disableTimer <= 0:
				break
		if css.selected_characters[side] == null:
			print("CHK FAIL selecting ", pick)
			get_tree().quit(1)
			return
		yield(sec(0.5), "timeout")
	yield(shot(tag + "_select"), "completed")
	check(not css.go_button.disabled, "Go disabled")
	css.go_button.emit_signal("pressed")
	yield(sec(3), "timeout")
	game = main.game
	var adapter
	for child in main.get_children():
		if child.has_method("_sync_portrait"):
			adapter = child
	yield(shot(tag), "completed")
	for side in [1, 2]:
		var original = main.get_node("%%P%dPortrait" % side)
		var tex = game.get_player(side).character_portrait
		check(original.texture == tex, "fighter texture changed")
		var copy = adapter._portraits.get(side)
		check(copy == null or not copy.is_visible_in_tree(), "unexpected replacement")
		check(original.is_visible_in_tree() and original.self_modulate.a > 0 and original.modulate.a > 0, "hidden portrait")
		check(original.stretch_mode == TextureRect.STRETCH_KEEP_CENTERED, "scaled portrait")
		check(original.rect_scale == Vector2.ONE, "resized portrait")
		print("CHK P", side, " native ", tex.get_size(), " mode ", original.stretch_mode, " position ", original.rect_global_position)
	yield(sec(0.2), "timeout")
	adapter.set_enabled(false)
	yield(sec(0.2), "timeout")
	yield(shot(tag + "_stock"), "completed")
	print("CHK ", tag, " ", "FAIL" if failed else "PASS")
	get_tree().quit(1 if failed else 0)
