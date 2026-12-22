# Switch Text font back and forth in a live match. Everything must follow and return.
func _look(hud):
	var out = []
	for part in ["Seconds", "Ticks", "Name1", "Name2", "BurstText1", "HpText2"]:
		var label = hud.get_node(part)
		out.append([part, label.get_font("font").font_data.font_path, label.rect_position])
	for label in hud.get_node("P2/Icons").get_children():
		out.append([label.text, label.get_font("font").font_data.font_path, label.rect_position, label.rect_scale])
	return out

func run():
	yield(sec(2.0), "timeout")
	yield(boot("Ninja", "Cowboy"), "completed")
	if not load("res://GearHUD/Art.gd").available():
		print("CHK skipped: this build has no Strive font")
		get_tree().quit()
		return
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var seen = []
	for value in [1, 0, 1, 0]:
		_set("text_font", value)
		yield(sec(0.5), "timeout")
		seen.append(_look(hud))
	print("CHK differs ", str(seen[0]) != str(seen[1]), " strive returns ", str(seen[0]) == str(seen[2]), " game returns ", str(seen[1]) == str(seen[3]))
	var strive = 0
	for row in seen[0]:
		strive += int("/strive" in row[1])
	print("CHK strive labels ", strive, " of ", seen[0].size())
	for row in seen[1]:
		if "/strive" in row[1]:
			print("CHK FAIL still strive ", row[0])
	get_tree().quit()

func _set(key, val):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key, val)
	page.refresh_values()

