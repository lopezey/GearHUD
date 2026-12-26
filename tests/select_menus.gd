# With the mouse, as a player does it: search for a fighter and pick it, choose a style and a
# random list, and click all over a fighter to change it. GEAR_STYLE picks the select style.
# Works with Your Only Select too, which changes picks its own way.
var css
var skin
var good = true

func check(what, ok):
	step(("ok    " if ok else "BAD   ") + what)
	good = good and ok

func move(at):
	at = at * OS.window_size / Vector2(640, 360)
	var e = InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)
	yield(sec(0.08), "timeout")

func click(at):
	yield(move(at), "completed")
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = BUTTON_LEFT
		e.pressed = down
		e.position = at * OS.window_size / Vector2(640, 360)
		e.global_position = e.position
		Input.parse_input_event(e)
		yield(get_tree(), "idle_frame")
	yield(sec(0.12), "timeout")

# What takes the mouse at a point, the last drawn first.
func under(at) -> String:
	var found = []
	_under(css, at, found)
	return str(found.slice(max(0, found.size() - 3), found.size() - 1)) if found.size() > 0 else "nothing"

func _under(n, at, found):
	if n is CanvasItem and not n.visible:
		return
	if n is Control and n.mouse_filter != Control.MOUSE_FILTER_IGNORE and n.get_global_rect().has_point(at):
		found.append(n.name)
	for c in n.get_children():
		_under(c, at, found)

func settle():
	yield(sec(0.15), "timeout")
	for i in range(80):
		if css.loads_settled():
			break
		yield(sec(0.05), "timeout")
	yield(sec(0.35), "timeout")

func picked(p):
	var d = css.selected_characters.get(p)
	return d.get("name", "") if d is Dictionary else ""

func at_card(card):
	return skin.to_global(Vector2(card[1], card[2] + (17 if skin.style == 0 else 0)))

func search(text):
	var line = skin.search.line_edit
	yield(click(line.get_global_rect().get_center()), "completed")
	check("typing goes to the search", line.has_focus())
	line.text = text
	line.emit_signal("text_changed", text)
	yield(sec(0.3), "timeout")

func menu(i, button, box, items, label):
	yield(click(button.get_global_rect().get_center()), "completed")
	yield(sec(0.25), "timeout")
	var r = box.get_global_rect()
	yield(shot("menu_%d_%s_%d" % [int(OS.get_environment("GEAR_STYLE")), label, i + 1]), "completed")
	check("P%d %s opens" % [i + 1, label], box.visible)
	check("P%d %s clear of its buttons %s %s" % [i + 1, label, r, button.get_global_rect()], not r.intersects(button.get_parent().get_global_rect()))
	check("P%d %s on screen" % [i + 1, label], Rect2(0, 0, 640, 360).encloses(r))
	var last = items.get_child(items.get_child_count() - 1).get_global_rect()
	var first = items.get_child(0).get_global_rect()
	check("P%d %s fits its lines %s" % [i + 1, label, last], r.end.y - last.end.y < 8 and r.end.y >= last.end.y and first.position.y >= r.position.y)
	check("P%d %s even sides" % [i + 1, label], abs((first.position.x - r.position.x) - (r.end.x - first.end.x)) <= 2)

func run():
	while get_node_or_null("/root/Main") == null:
		yield(get_tree(), "idle_frame")
	yield(sec(2), "timeout")
	main = get_node("/root/Main")
	look()
	var custom = get_node("/root/Custom")
	for n in ["Middle Apprentice", "Test", "Vaporwave"]:
		custom.save_style({"style_name": n, "character_color": Color.red, "use_outline": false, "outline_color": Color.white})
	var style = int(OS.get_environment("GEAR_STYLE"))
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option("character_select_style", style)
	page.refresh_values()
	main._on_game_started(true)
	yield(sec(1.5), "timeout")
	css = main.get_node("%CharacterSelect")
	skin = css.get_node("GearSelect")

	yield(search("cow"), "completed")
	yield(shot("search_%d" % style), "completed")
	check("search leaves %d" % skin.cards.size(), skin.cards.size() == 1)
	var at = at_card(skin.cards[0])
	print("CHK search card at ", at, " under ", under(at))
	yield(click(at), "completed")
	yield(settle(), "completed")
	check("a searched fighter can be picked: " + picked(1), "Cowboy" in picked(1))
	yield(search("o"), "completed")
	var many = skin.cards.size()
	var other = skin.cards[many - 1][0].name
	yield(click(at_card(skin.cards[many - 1])), "completed")
	yield(settle(), "completed")
	check("and the last of %d: %s" % [many, picked(2)], many > 1 and picked(2) == other)
	skin.search.clear_search()
	yield(sec(0.3), "timeout")

	for i in [0, 1]:
		var d = skin._sides[i][0]
		yield(menu(i, d.style_menu_button, d.style_menu, d.style_items, "styles"), "completed")
		var line = d.style_items.get_child(2).get_global_rect().get_center()
		print("CHK line at ", line, " under ", under(line))
		yield(click(line), "completed")
		check("P%d style chosen" % (i + 1), d.selected_style != null and d.selected_style.style_name == "Test" and not d.style_menu.visible)
		yield(menu(i, d.random_menu_button, d.random_menu, d.random_items, "random"), "completed")
		yield(click(d.random_menu_button.get_global_rect().get_center()), "completed")
		check("P%d random closes on its button" % (i + 1), not d.random_menu.visible)
		d.random_menu.hide()

	if true:
		for p in [1, 2]:
			var art = skin._sides[p - 1][1]
			if art.texture == null:
				continue  # some fighters have no big picture
			var r = skin._region(art.texture)
			var x = art.texture.get_size().x - r.end.x if art.flip_h else r.position.x
			var body = Rect2(art.rect_global_position + Vector2(x, r.position.y) * art.rect_scale, r.size * art.rect_scale)
			var hits = 0
			var tried = 0
			var missed = []
			for gx in range(6):
				for gy in range(5):
					var q = body.position + body.size * Vector2((gx + 0.5) / 6.0, (gy + 0.5) / 5.0)
					if not Rect2(0, 24, 640, 310).has_point(q):
						continue
					var taken = false  # by a roster card or button drawn over the fighter
					for b in css.buttons + [css.go_button, skin._sides[p - 1][0].style_menu_button, skin._sides[p - 1][0].random_menu_button]:
						taken = taken or b.get_global_rect().has_point(q)
					if taken:
						continue
					tried += 1
					yield(move(q), "completed")
					if skin.hint(p - 1):
						hits += 1
					else:
						missed.append([q.round(), under(q)])
			print("CHK P%d body %s" % [p, body])
			for m in missed:
				print("CHK   miss ", m)
			check("P%d can be changed from %d of %d places on it" % [p, hits, tried], hits == tried and tried > 5)
	step("select menus " + ("PASS" if good else "FAIL"))
	get_tree().quit(0 if good else 1)
