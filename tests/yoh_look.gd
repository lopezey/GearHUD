# The same match in the real HUD and in the .yoh style. Set YOH_STYLE to load the style.
func run():
	var pair = OS.get_environment("YOH_PAIR").split(",") if OS.get_environment("YOH_PAIR") != "" else ["Ninja", "Cowboy"]
	yield(boot(pair[0], pair[1], {}), "completed")
	var path = OS.get_environment("YOH_STYLE")
	if path != "":
		for n in get_tree().root.get_children() + get_node("/root/ModLoader").get_children() + main.get_children():
			if n.get_script() != null and n.get_script().resource_path == "res://YourOnlyHUD/ModMain.gd":
				var s = n.exchange.read_file(path, n, true)
				print("CHK ", "ok   " if s != null and not n.bridge.installed() else "FAIL ", "style loads without GearHUD")
				Directory.new().make_dir_recursive(n.exchange.LOCAL)
				Directory.new().copy(path, n.exchange.LOCAL + "gear_pixel.yoh")
				var listed = false
				for row in n.exchange.local_rows(n):
					listed = listed or row.data.title == s.title
				print("CHK ", "ok   " if listed else "FAIL ", "shows in the styles list")
				var saved = n.read_presets()
				saved.profiles[n.COUNT] = s
				n.save_settings(saved.profiles, n.COUNT)
				n.settings = n.read_settings()
				n.refresh()
	yield(sec(2.5), "timeout")
	yield(shot("yoh_full"), "completed")
	game.p1.hp = int(game.p1.MAX_HEALTH * 0.6)
	game.p2.hp = int(game.p2.MAX_HEALTH * 0.2)
	game.p1.bursts_available = 0
	game.p1.burst_meter = int(game.p1.MAX_BURST_METER * 0.4)
	game.p1.super_meter = int(game.p1.MAX_SUPER_METER * 0.5)
	game.p2.supers_available = 3
	game.p1.air_movements_left = 0
	game.p1.feints = 1
	yield(sec(1.5), "timeout")
	yield(shot("yoh_hurt"), "completed")
	get_tree().quit(0)
