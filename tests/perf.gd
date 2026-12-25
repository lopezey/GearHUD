# Uncapped frame cost of each HUD moment. Also runs on older builds, to compare against.
func _time(label, secs = 1.6):
	yield(sec(0.25), "timeout")
	var all = []
	var end = OS.get_ticks_msec() + int(secs * 1000)
	var last = OS.get_ticks_usec()
	while OS.get_ticks_msec() < end:
		yield(VisualServer, "frame_post_draw")
		var now = OS.get_ticks_usec()
		all.append(now - last)
		last = now
	all.sort()
	print("CHK ", label, " median_us=", all[all.size() / 2], " p99_us=", all[int(all.size() * 0.99)], " worst_us=", all[-1])

func _hp(side, share):
	var f = game.get_player(side)
	f.hp = int(f.MAX_HEALTH * share)

func run():
	yield(sec(1.0), "timeout")
	OS.vsync_enabled = false
	Engine.target_fps = 0
	yield(boot("Ninja", "Cowboy", {"char_distance": 20, "starting_meter": "2.0"}), "completed")
	yield(_time("intro", 2.0), "completed")
	yield(sec(1.5), "timeout")
	yield(turn("GroundedPunch", null, "HSlash", null), "completed")
	yield(sec(1.0), "timeout")
	yield(_time("waiting"), "completed")
	_hp(1, 0.15)
	_hp(2, 0.15)
	yield(_time("both_low_hp"), "completed")
	_hp(1, 1.0)
	_hp(2, 1.0)
	# Every count is new, so this includes first-time number loading.
	for n in range(2, 40):
		game.p1.visible_combo_count = n
		yield(get_tree(), "idle_frame")
	var peak = 0
	for n in range(40, 100):
		game.p1.visible_combo_count = n
		var t = OS.get_ticks_usec()
		yield(VisualServer, "frame_post_draw")
		yield(VisualServer, "frame_post_draw")
		peak = max(peak, OS.get_ticks_usec() - t)
	print("CHK combo_change_worst_us=", peak)
	yield(_time("combo99"), "completed")
	game.p1.visible_combo_count = 0
	yield(sec(1.5), "timeout")
	var ko = null
	for c in game.get_children():
		if c.has_method("play") and c.has_method("set_shown"):
			ko = c
	for k in [[1, "SLASH!", "PLAYER 1 WIN"], [1, "TIME'S UP", "PLAYER 1 WIN"]]:
		ko.play(k[0], k[1], k[2])
		yield(_time("ko " + k[1]), "completed")
	ko.stop()
	# The big COUNTER!: its first frame, then the rest. Older builds also take the side.
	yield(boot("Ninja", "Cowboy", {"char_distance": 20}), "completed")
	yield(sec(2.5), "timeout")
	var counter = game.get_child(0)
	var t0 = OS.get_ticks_usec()
	if "hold_until" in counter and counter.get("slam_time") != null:
		counter.play(1, 1.0)
	else:
		counter.play(1.0)
	yield(VisualServer, "frame_post_draw")
	yield(VisualServer, "frame_post_draw")
	print("CHK counter_first_two_frames_us=", OS.get_ticks_usec() - t0)
	yield(_time("counter", 0.6), "completed")
	print("CHK static_mb=", OS.get_static_memory_usage() / 1048576.0, " texture_mb=", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, " video_mb=", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " orphans=", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	print("CHK webp ", Image.new().has_method("load_webp_from_buffer"))
	if ResourceLoader.exists("res://GearHUD/Art.gd"):
		var art = load("res://GearHUD/Art.gd")
		var sizes = []
		for k in art.CACHE:
			if art.CACHE[k] is Texture:
				var t = art.CACHE[k]
				sizes.append([t.get_width() * t.get_height() * 4 / 1048576.0, k, t.get_size()])
		sizes.sort()
		sizes.invert()
		var sum_mb = 0.0
		for x in sizes:
			sum_mb += x[0]
		print("CHK art_mb ", sum_mb, " biggest ", sizes.slice(0, 5))
		art.CACHE.clear()
		for n in ["ko_slash", "ko_perfect", "ko_draw", "ko_time", "splatter", "rock", "num8", "num_word8", "num_word0"]:
			var t = OS.get_ticks_usec()
			art.tex(n)
			printt("CHK decode_us", n, OS.get_ticks_usec() - t)
	get_tree().quit()
