# Online, a modded fighter the other player doesn't have is dimmed in all three select styles.
# Run it with at least two character mods; the last one is the one the opponent lacks:
#   python tests/test_in_game.py tests/select_missing.gd one.zip two.zip
# For the plain game's own look, use an empty mod zip instead of GearHUD: --stock.
func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	main = get_node("/root/Main")
	yield(sec(2.5), "timeout")
	look()
	main._on_game_started(true)
	yield(sec(2), "timeout")
	var css = main.get_node("%CharacterSelect")
	var net = get_node("/root/Network")
	var customs = []
	for b in css.buttons:
		if is_instance_valid(b) and css.isCustomChar(b.name):
			customs.append(b)
	var page = null
	if main.has_node("ModOptions"):
		page = main.get_node("ModOptions").menu.menus.get("GearHUD")
	var gone = customs.back()
	var all = css.hash_to_folder.keys()
	var some = []
	for h in all:
		if not css.name_to_folder[gone.name] in css._folders_for_char_hashes([h]):
			some.append(h)
	var good = customs.size() > 1 and some.size() < all.size()
	var skin = css.get_node_or_null("GearSelect")
	for online in [false, true]:
		css.singleplayer = not online
		net.player1_chars = all if online else []
		net.player2_chars = some if online else []
		for style in ([0, 1, 2, 3, 4] if page != null else [0]):
			if page != null:
				page.set_option("character_select_style", style)
				page.refresh_values()
			yield(sec(0.8), "timeout")
			skin = css.get_node_or_null("GearSelect")
			if skin != null:
				for b in css.buttons:
					if is_instance_valid(b) and skin.missing(b) != (online and css.name_to_folder.get(b.name) == css.name_to_folder[gone.name]):
						good = false
						print("CHK wrong ", b.name, " ", skin.missing(b))
			yield(shot("missing_%s_%d" % ["online" if online else "local", style]), "completed")
	print("CHK disabled by the game ", gone.name, " ", gone.disabled, " others ", customs[0].disabled)
	good = good and gone.disabled and not customs[0].disabled
	# Everyone is disabled after a pick, but only the missing one is dimmed.
	for b in css.buttons:
		b.disabled = true
	yield(sec(0.3), "timeout")
	good = good and (skin == null or (skin.missing(gone) and not skin.missing(customs[0])))
	print("CHK select missing ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
