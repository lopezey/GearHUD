# Names too long for a portrait: whole where they fit, never squeezed, in every select style.
var good = true

func check(what, ok):
	step(("ok    " if ok else "BAD   ") + what)
	good = good and ok

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2), "timeout")
	main = get_node("/root/Main")
	look()
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	main._on_game_started(true)
	yield(sec(1.5), "timeout")
	var css = main.get_node("%CharacterSelect")
	var names = ["Beast (Remastered)", "Swordswayer", "Divine General", "Supercalifragilistic", "Éxécutionneur Noir"]
	for i in range(5):
		css.bttContainer.get_child(i).text = names[i]
	for style in [0, 3, 1, 2, 4]:
		page.set_option("character_select_style", style)
		page.refresh_values()
		yield(sec(0.4), "timeout")
		var skin = css.get_node("GearSelect")
		for side in [0, 1]:
			skin._sides[side][7].text = names[4 - side]
		yield(sec(0.1), "timeout")
		check("style %d draws them all" % style, skin.cards.size() == 5)
		yield(shot("long_%d" % style), "completed")
	var skin = css.get_node("GearSelect")
	check("accents are not left to the hairline font", skin._label.get_fallback(0) == load("res://GearHUD/Art.gd").PIXEL_FONT if skin.strive else true)
	step("long names " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
