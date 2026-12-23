# Builds GearHUD's default pixel look as a Your Only HUD style (.yoh) that needs no GearHUD.
#   GEAR_BOX=5 python tests/test_in_game.py tools/make_yoh.gd <YourOnlyHUD.zip>
# The style lands in that box's shots folder as gear_pixel.yoh.
const Grid = preload("res://YourOnlyHUD/ShapeGrid.gd")
var host

func _pixels(polys):
	var out = {}
	for poly in polys:
		var low = poly[0]
		var high = poly[0]
		for p in poly:
			low = Vector2(min(low.x, p.x), min(low.y, p.y))
			high = Vector2(max(high.x, p.x), max(high.y, p.y))
		for y in range(floor(low.y), ceil(high.y)):
			for x in range(floor(low.x), ceil(high.x)):
				if Geometry.is_point_in_polygon(Vector2(x + 0.501, y + 0.501), poly):
					out[Vector2(x, y)] = true
	return out

func _minus(a, b):
	var out = {}
	for p in a:
		if not b.has(p):
			out[p] = true
	return out

func _within(a, box):
	var out = {}
	for p in a:
		if box.has_point(p):
			out[p] = true
	return out

func _mirror(a):
	var out = {}
	for p in a:
		out[Vector2(639 - p.x, p.y)] = true
	return out

func _mask(set, at, w, h):
	var bits = PoolByteArray()
	bits.resize(int((w * h + 7) / 8))
	for i in range(bits.size()):
		bits[i] = 0
	for p in set:
		var i = int((p.y - at.y) * w + p.x - at.x)
		bits[i >> 3] |= 128 >> (i % 8)
	return Grid.pack_pixels(bits, w, h)

func _row(fields):
	var row = host.widgets.TEMPLATE.duplicate()
	for k in fields:
		assert(row.has(k))
		row[k] = fields[k]
	return row

# A flat piece of art exactly where these pixels are.
func _piece(set, tone, side = 1, behind = false):
	var low = set.keys()[0]
	var high = low
	for p in set:
		low = Vector2(min(low.x, p.x), min(low.y, p.y))
		high = Vector2(max(high.x, p.x), max(high.y, p.y))
	var w = int(max(16, high.x - low.x + 1))
	var h = int(max(4, high.y - low.y + 1))
	return _row({"source": 9, "shape": 5, "side": side, "x": int(low.x + floor(w / 2)), "y": int(low.y + floor(h / 2)), "width": w, "height": h,
		"mask": _mask(set, low, w, h), "color": tone.to_html(false), "segments": 1, "number": false, "behind": behind})

func _poly(node):
	return node.transform.xform(node.polygon)

func run():
	yield(boot("Ninja", "Cowboy", {}), "completed")
	yield(sec(1), "timeout")
	for n in get_tree().root.get_children() + get_node("/root/ModLoader").get_children() + main.get_children():
		if n.get_script() != null and n.get_script().resource_path == "res://YourOnlyHUD/ModMain.gd":
			host = n
	host.bridge.adapter.set_enabled(true)  # a fresh Your Only HUD starts on the game's own HUD
	yield(sec(0.3), "timeout")
	var gear = main.get_node("HudLayer/HudLayer/GearHud")
	var one = gear.get_node("P1")
	var clock = gear.get_node("Clock")
	var s = host.defaults()
	s.title = "Gear HUD Pixel"
	s.base_hud = 1
	s.native_bars = false
	s.mirror = false

	# Health. It starts at the portrait ring instead of running on beneath it.
	var bar = host.bridge.bar_look()
	for k in bar:
		s[k] = bar[k]
	for k in ["", "2"]:
		s["width" + k] = 216
		s["height" + k] = 10
		s["lift" + k] = -5
	s.mask = Grid.slab(216, 10, 3)
	s.inset = -12
	s.inset2 = -11
	s.prediction = Color("c4182a")
	s.hp_follow = true

	# Names sit on the bar, in the game's font with an outline so an empty bar stays readable.
	for k in ["name", "name2"]:
		s[k + "_x"] = 16 if k == "name" else -16
		s[k + "_y"] = 12
		s[k + "_color"] = Color("f4f1e8")
		s[k + "_outline"] = 1
	s.portrait_x = -1
	s.portrait_y = -1
	s.portrait_x2 = 1
	s.portrait_y2 = -1

	var ring = _pixels([_poly(one.get_node("PortraitRing"))])
	var hole = _pixels([_poly(one.get_node("PortraitHole"))])
	var thorn = one.get_node("PortraitThorn1").color
	var spikes = _minus(_pixels([_poly(one.get_node("PortraitThorn1")), _poly(one.get_node("PortraitThorn2")), _poly(one.get_node("PortraitThorn3"))]), ring)
	var over = Rect2(61, 15, 15, 16)  # where the bar's end would cover the ring
	var frame = _pixels([_poly(one.get_node("OptionsFrame"))])
	for side in [1, 2]:
		var parts = [[spikes, thorn, true], [_minus(frame, ring), one.get_node("OptionsFrame").color, true],
			[_within(_minus(ring, hole), over), Color.black, false], [_within(hole, over), one.get_node("PortraitHole").color, false]]
		for part in parts:
			s.widgets.append(_piece(part[0] if side == 1 else _mirror(part[0]), part[1], side, part[2]))
		var face = _row({"source": 10, "shape": 5, "side": side, "width": 44, "height": 44, "mask": _mask(ring, Vector2(30, 12), 44, 44), "color": "000000",
			"back": one.get_node("PortraitHole").color.to_html(false), "center": 91, "segments": 1, "number": false, "pulse": 1, "pulse_hp": 25, "glow": "c4182a"})
		s.meters.append(face)
		var x = 237 if side == 1 else 403
		var shared = {"side": side, "shape": 5, "gap": 1, "border": 1, "glass": 48, "back": "0b0c10", "light": 2, "number": false, "reverse": side == 2}
		var burst = {"source": 1, "x": x, "y": 36, "width": 80, "height": 10, "mask": Grid.slab(80, 10, 3), "segments": 1, "notch": 75, "color": "1a4671", "live": true, "alt": "1d8df5",
			"shine": "24629c", "label": "BURST!!", "ready": true, "text": "f4f1e8", "text_x": 1 if side == 1 else -1}
		var top = gear.SUPER_TOP
		# Shorter than Burst, so the level beside it stays clear of the clock.
		var sup = {"source": 2, "x": int(top.x + 33) if side == 1 else int(607 - top.x), "y": int(top.y + 4), "width": 66, "height": 8, "mask": Grid.slab(66, 8, 3),
			"segments": 4, "color": "d440b6", "shine": "ff7a81", "label": " ", "icons": true, "live": true, "alt": "e0245e"}
		for fields in [burst, sup]:
			fields.merge(shared)
			s.meters.append(_row(fields))
		for kind in ["air", "cancel"]:
			var at = Vector2(101 if kind == "air" else 163, 50)
			var look = host.bridge.piece_look(kind)
			look.merge({"source": 3 if kind == "air" else 4, "side": side, "shape": 5, "x": int(at.x) if side == 1 else int(640 - at.x), "y": 50, "segments": 1,
				"number": false, "reverse": side == 2, "label": "Air Options" if kind == "air" else "Free Cancels"})
			# The ring goes over the plate's outer end.
			var old = Grid.unpack_pixels(look.mask)
			var from = at - Vector2(floor(old[0] / 2), floor(old[1] / 2))
			var kept = {}
			for i in range(old[0] * old[1]):
				var p = from + Vector2(i % old[0], int(i / old[0]))
				if old[2][i >> 3] & (128 >> (i % 8)) and not ring.has(p):
					kept[p] = true
			look.mask = _mask(kept, from, old[0], old[1])
			s.meters.append(_row(look))

	# Clock.
	var rim = _pixels([_poly(clock.get_node("Ring"))])
	var face = _pixels([_poly(clock.get_node("Face"))])
	var thorns = []
	for n in ["ThornL1", "ThornL2", "ThornR1", "ThornR2", "ThornDown"]:
		thorns.append(_poly(clock.get_node(n)))
	var logo = {}
	for c in clock.get_children():
		if c is Sprite:
			var img = c.texture.get_data()
			img.lock()
			for y in range(c.region_rect.size.y):
				for x in range(c.region_rect.size.x):
					if img.get_pixelv(c.region_rect.position + Vector2(x, y)).a > 0.5:
						logo[c.position + Vector2(x, y)] = true
			img.unlock()
			logo = [logo, c.modulate]
	s.widgets.append(_piece(_minus(_pixels(thorns), rim), clock.get_node("ThornL1").color))
	s.widgets.append(_piece(_minus(rim, face), clock.get_node("Ring").color))
	s.widgets.append(_piece(face, clock.get_node("Face").color))
	s.widgets.append(_piece(logo[0], logo[1]))
	s.meters.append(_row({"source": 8, "shape": 4, "x": 320, "y": 27, "width": 52, "height": 52, "font": 2, "text_size": 27, "text_x": 1, "text_y": -6,
		"color": "f4f1e8", "text": "d6ebfb", "unit": 2, "live": true, "alt": "ff4a38", "notice": 42, "segments": 1}))

	print("CHK extras ", s.widgets.size(), " meters ", s.meters.size(), " valid ", host.widgets.valid(s.widgets), " ", host.widgets.valid(s.meters, true))
	for row in s.meters:
		if not host.widgets.valid([row], true):
			var bad = row.duplicate()
			bad.erase("mask")
			print("CHK FAIL meter ", bad)
	var path = OS.get_environment("HUD_SHOTS") + "/gear_pixel.yoh"
	print("CHK ", "ok   " if host.exchange.write_file(path, s, host) else "FAIL ", "style written and read back")
	get_tree().quit(0)
