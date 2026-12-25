extends Reference
# Alternate Character Select layouts for Gear HUD:
#   style == 1: Guilty Gear XX Slash / AC+R radial concentric wheel (16 outer + 8 inner = 24)
#   style == 2: Guilty Gear Xrd REV 2 gothic honeycomb cluster (24 hex cells around center RANDOM)
# All static polygons are precomputed once in setup() for zero per-frame trig overhead.

const INK = Color("0b0c10")
const BONE = Color("f4f1e8")
const GOLD = Color("ffd415")
const RED = Color("c4182a")
const P1_COL = Color("aca2ff")
const P2_COL = Color("ff7a81")
const P1_WING = Color("221c38")
const P2_WING = Color("38141c")
const TEAL = Color("28c89e")
const BRONZE = Color("c45424")
const AMBER = Color("e89b2d")

var style = 1
var slots = []        # Array of {pos, outer_poly, inner_poly, tag_pos, icon_size, hit}
var _bg_polys = []    # Array of [PoolVector2Array, Color] precomputed once
var _core_outer = PoolVector2Array()
var _core_inner = PoolVector2Array()
var _core_arcs = []
var _xl_font = null


func _ring_arc(cx, cy, r0, r1, a0, a1, steps) -> PoolVector2Array:
	var pts = PoolVector2Array()
	for i in range(steps + 1):
		var a = lerp(a0, a1, float(i) / float(steps))
		pts.append(Vector2(cx + cos(a) * r1, cy + sin(a) * r1))
	for i in range(steps, -1, -1):
		var a = lerp(a0, a1, float(i) / float(steps))
		pts.append(Vector2(cx + cos(a) * r0, cy + sin(a) * r0))
	return pts


func _circle(cx, cy, r, steps) -> PoolVector2Array:
	var pts = PoolVector2Array()
	for i in range(steps):
		var a = TAU * float(i) / float(steps)
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return pts


func _hex(cx, cy, r) -> PoolVector2Array:
	var pts = PoolVector2Array()
	for i in range(6):
		var a = -PI * 0.5 + TAU * float(i) / 6.0
		pts.append(Vector2(cx + cos(a) * r, cy + sin(a) * r))
	return pts


func _seg(p0: Vector2, p1: Vector2, w: float) -> PoolVector2Array:
	var d = (p1 - p0).normalized()
	var n = Vector2(-d.y, d.x) * (w * 0.5)
	return PoolVector2Array([p0 - n, p1 - n, p1 + n, p0 + n])


func setup(skin, sel_style: int) -> void:
	style = sel_style
	_xl_font = skin._font(27, 0)
	slots.clear()
	_bg_polys.clear()
	_core_arcs.clear()
	if style == 1:
		_build_ggxx()
	else:
		_build_xrd()


func _build_ggxx() -> void:
	var cx = 320.0
	var cy = 172.0
	var r_in = 32.0
	var r_mid = 76.0
	var r_out = 124.0
	var rim = Color("4a382c")
	var web = Color("1d3f8c")
	_bg_polys.append([PoolVector2Array([Vector2(262, 22), Vector2(378, 22), Vector2(396, 170), Vector2(244, 170)]), INK])
	for t in range(24):
		var a = TAU * float(t) / 24.0
		_bg_polys.append([_ring_arc(cx, cy, r_out + 2, r_out + 7, a - 0.07, a + 0.07, 2), rim.darkened(0.25)])
	_bg_polys.append([_circle(cx, cy, r_out + 4, 48), rim])
	_bg_polys.append([_circle(cx, cy, r_out + 1, 48), Color("141014")])
	for rr in [r_in + 10, r_mid, r_out - 14]:
		_bg_polys.append([_ring_arc(cx, cy, rr - 1, rr, 0, TAU, 48), web])
	for s in range(16):
		var a = -PI * 0.5 + TAU * float(s) / 16.0
		_bg_polys.append([_seg(Vector2(cx + cos(a) * r_in, cy + sin(a) * r_in), Vector2(cx + cos(a) * r_out, cy + sin(a) * r_out), 1.0), web])
	# 16 outer wedges
	for i in range(16):
		var a0 = -PI * 0.5 + TAU * float(i) / 16.0 + 0.032
		var a1 = -PI * 0.5 + TAU * float(i + 1) / 16.0 - 0.032
		var am = (a0 + a1) * 0.5
		var rm = (r_mid + r_out) * 0.5
		slots.append({
			"pos": Vector2(cx + cos(am) * rm, cy + sin(am) * rm),
			"outer": _ring_arc(cx, cy, r_mid + 2, r_out - 2, a0, a1, 5),
			"inner": _ring_arc(cx, cy, r_mid + 4, r_out - 4, a0 + 0.015, a1 - 0.015, 5),
			"tag": Vector2(cx + cos(am) * (r_out - 1), cy + sin(am) * (r_out - 1)),
			"icon": 20.0,
			"hit": Vector2(28, 28),
		})
	# 8 inner wedges
	for i in range(8):
		var a0 = -PI * 0.5 + TAU * float(i) / 8.0 + 0.06
		var a1 = -PI * 0.5 + TAU * float(i + 1) / 8.0 - 0.06
		var am = (a0 + a1) * 0.5
		var rm = (r_in + r_mid) * 0.5
		slots.append({
			"pos": Vector2(cx + cos(am) * rm, cy + sin(am) * rm),
			"outer": _ring_arc(cx, cy, r_in + 3, r_mid - 2, a0, a1, 6),
			"inner": _ring_arc(cx, cy, r_in + 5, r_mid - 4, a0 + 0.025, a1 - 0.025, 6),
			"tag": Vector2(cx + cos(am) * (r_mid - 2), cy + sin(am) * (r_mid - 2)),
			"icon": 18.0,
			"hit": Vector2(26, 26),
		})
	_core_outer = _circle(cx, cy, r_in + 2, 32)
	_core_inner = _circle(cx, cy, r_in - 6, 32)
	_core_arcs = [
		[_ring_arc(cx, cy, r_in - 5, r_in + 1, 0, TAU, 32), TEAL],
		[_ring_arc(cx, cy, r_in - 12, r_in - 9, 0.2, 2.4, 16), TEAL.darkened(0.25)],
		[_ring_arc(cx, cy, r_in - 12, r_in - 9, 3.3, 5.5, 16), TEAL.darkened(0.25)],
	]


func _build_xrd() -> void:
	var cx = 320.0
	var cy = 180.0
	var hr = 20.0
	# Hide main menu's stray blue ring behind the upper honeycomb
	_bg_polys.append([PoolVector2Array([Vector2(262, 21), Vector2(378, 21), Vector2(396, 170), Vector2(244, 170)]), INK])
	# True interlocking 7-row staggered honeycomb: 4 + 5 + 6 + 4 (+ center RND) + 6 + 5 + 4 = 34 hexes
	var rows = [
		[-1.5, -0.5, 0.5, 1.5],
		[-2.0, -1.0, 0.0, 1.0, 2.0],
		[-2.5, -1.5, -0.5, 0.5, 1.5, 2.5],
		[-2.0, -1.0, 1.0, 2.0],
		[-2.5, -1.5, -0.5, 0.5, 1.5, 2.5],
		[-2.0, -1.0, 0.0, 1.0, 2.0],
		[-1.5, -0.5, 0.5, 1.5],
	]
	for r_idx in range(rows.size()):
		var y = cy + (r_idx - 3) * 30.5
		for col in rows[r_idx]:
			var x = cx + col * 35.5
			_bg_polys.append([_hex(x, y, hr + 2.5), Color("161216")])
			slots.append({
				"pos": Vector2(x, y),
				"outer": _hex(x, y, hr),
				"inner": _hex(x, y, hr - 2.5),
				"tag": Vector2(x, y - hr + 2),
				"icon": 19.0,
				"hit": Vector2(28, 28),
			})
	_core_outer = _hex(cx, cy, hr + 2.0)
	_core_inner = _hex(cx, cy, hr - 2.0)
	_core_arcs = []


func place_roster(skin, entries: Array) -> void:
	var scroll = skin.css.scroll_container
	skin._place(scroll, 176, 44, 288, 260)
	var total = min(slots.size(), entries.size() - skin.page * slots.size())
	for idx in range(entries.size()):
		var b = entries[idx]
		var j = idx - skin.page * slots.size()
		if j < 0 or j >= total:
			skin._apply_value(b, "rect_position", Vector2(-2000, -2000))
			continue
		var s = slots[j]
		skin._save(b, "rect_position")
		skin._apply_value(b, "rect_scale", s.hit / b.rect_size)
		b.rect_global_position = skin.to_global((s.pos - s.hit * 0.5).round())
		skin.cards.append([b, s.pos.x, s.pos.y, j])


func _draw_xl(skin, text: String, cx: float, cy: float, shadow: Color, max_w: float) -> void:
	if text == "":
		return
	var width = _xl_font.get_string_size(text).x
	var factor = min(1.0, max_w / max(1.0, width))
	var base = Vector2(round(cx - width * factor * 0.5), round(cy + _xl_font.get_ascent() - _xl_font.get_height() * 0.5))
	skin.draw_set_transform(base + Vector2(2, 2), 0, Vector2(factor, 1))
	skin.draw_string(_xl_font, Vector2.ZERO, text, shadow)
	skin.draw_set_transform(base, 0, Vector2(factor, 1))
	skin.draw_string(_xl_font, Vector2.ZERO, text, Color.white)
	skin.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func draw_screen(skin, picks: Array, showns: Array, wms: Array) -> void:
	# Top header bar (center hosts the MATCH RULES drawer button; extends full width on ultrawide)
	var pad = max(0.0, skin.position.x)
	if style == 1:
		skin._bar(-pad, 0, 640 + pad * 2, 22, 0, Color("141010"))
		skin._bar(-pad, 21, 640 + pad * 2, 2, 0, BRONZE)
		skin._text("CHALLENGER", 104, 11, 140, Color("ff7a38"))
		skin._text("VERSUS MODE", 536, 11, 140, Color("ff7a38"))
	else:
		skin._bar(-pad, 0, 640 + pad * 2, 21, 0, Color("160e10"))
		skin._bar(-pad, 20, 640 + pad * 2, 2, 0, AMBER)
		skin._text("VERSUS MODE", 96, 10, 140, AMBER)
		skin._text("SELECT YOUR FIGHTER", 540, 10, 150, AMBER)

	# Precomputed wheel or honeycomb backdrop
	for item in _bg_polys:
		skin.draw_colored_polygon(item[0], item[1])

	# Draw all 24 slots (occupied with cards, empty slots as subtle dark frames)
	var card_map = {}
	for card in skin.cards:
		card_map[card[3]] = card[0]
	var default_border = Color("5c544d") if style == 1 else Color("786448")
	var default_fill = Color("1d1d24") if style == 1 else Color("1c1718")
	for j in range(slots.size()):
		var s = slots[j]
		var b = card_map.get(j)
		if b == null or not is_instance_valid(b):
			skin.draw_colored_polygon(s.outer, default_border.darkened(0.45))
			skin.draw_colored_polygon(s.inner, INK)
			continue
		var tag = ""
		for i in [0, 1]:
			if picks[i] == b.name:
				tag += str(i + 1)
		var gone = tag == "" and skin.missing(b)
		var hot = not gone and (b.is_hovered() or b.has_focus())
		var border = skin.side_tint(skin.css.current_player - 1) if hot else default_border
		var fill = default_fill
		if gone:
			border = default_border.darkened(0.45)  # as an empty slot
			fill = INK
		if tag != "":
			border = P1_COL if tag.begins_with("1") else P2_COL
			fill = P1_WING if tag.begins_with("1") else P2_WING
		elif hot:
			fill = P1_WING if skin.css.current_player == 1 else P2_WING
		skin.draw_colored_polygon(s.outer, border)
		skin.draw_colored_polygon(s.inner, fill)
		# Portrait inside wedge/hex
		var figure = b.get_node_or_null("CCFigureClip/Figure") if skin._other else null
		var icon = figure if figure != null else b.get_node_or_null("ClipContents/TextureRect")
		if icon != null and icon.texture != null:
			var tex = icon.texture
			var r = skin._region(tex)
			var sz = (r.size * (s.icon / max(1.0, max(r.size.x, r.size.y)))).round()
			var dest = Rect2((s.pos - sz * 0.5).round(), sz)
			var tint = skin.GONE if gone else Color.white if (hot or tag != "") else Color(0.72, 0.74, 0.80, 0.92)
			tint.a *= b.modulate.a * (figure.self_modulate.a if figure != null else 1.0)
			skin.draw_texture_rect_region(tex, dest, r, tint)
		# Character Codex prompt over active slot
		var prompt = b.get_node_or_null("CharSelectOptionsPrompt")
		if prompt != null and prompt.visible:
			skin._draw_codex_prompt(prompt, s.pos.x, s.pos.y - 17)
			continue
		# P1 / P2 corner badge
		if tag != "":
			for k in range(tag.length()):
				var ch = tag[k]
				var p1_t = (ch == "1")
				var tc = P1_COL if p1_t else P2_COL
				var tp = s.tag + Vector2(-8 + k * 14 if tag.length() > 1 else 0, 0)
				skin._bar(tp.x - 6, tp.y - 5, 12, 10, 2, tc)
				skin._text(ch, tp.x + 1, tp.y, 11, INK, false, true)

	# Center RANDOM orb / hex
	var rnd_hot = skin.search.random_button.is_hovered() or skin.search.random_button.has_focus()
	if style == 1:
		skin.draw_colored_polygon(_core_outer, Color("090b10"))
		for arc in _core_arcs:
			skin.draw_colored_polygon(arc[0], Color.white if rnd_hot else arc[1])
		skin.draw_colored_polygon(_core_inner, Color("1a3234") if rnd_hot else Color("101820"))
		skin._text("RANDOM", 320, 172, 50, Color.white if rnd_hot else TEAL)
	else:
		skin.draw_colored_polygon(_core_outer, GOLD if rnd_hot else RED)
		skin.draw_colored_polygon(_core_inner, RED if rnd_hot else Color("3a1218"))
		skin._text("?", 320, 178, 24, Color.white, true, true)
		skin._text("RND", 320, 191, 30, GOLD)

	# Side fighter names, wordmarks, CLICK TO CHANGE, and STYLES / ?
	for i in [0, 1]:
		var left = (i == 0)
		var d = 1 if left else -1
		var col = P1_COL if left else P2_COL
		var nx = 82 if left else 558
		if style == 1:
			if wms[i] != null and wms[i][0] != null:
				skin._banner_wordmark(wms[i][0], nx, 292)
			else:
				_draw_xl(skin, showns[i].to_upper(), nx, 292, col, 152.0)
		else:
			# Xrd Rev 2 angled brush-slash name ribbon
			var tall = 5 if skin.strive else 0  # the Strive capitals are taller
			skin._bar(4 if left else 476, 276 - tall, 160, 28 + tall, 10 * d, INK)
			skin._bar(4 if left else 476, 302, 160, 3, 2 * d, col)
			skin._text("PLAYER " + str(i + 1), 40 if left else 600, 282 - tall, 70, col, false, true)
			if wms[i] != null and wms[i][0] != null:
				skin._banner_wordmark(wms[i][0], nx, 294)
			else:
				skin._text(showns[i].to_upper(), nx, 292 if skin.strive else 294, 144, Color.white, true, true)
		if skin.hint(i):
			var hx = 14 if left else 514
			var hy = 256 if style == 1 else 248  # clear of the PLAYER label
			skin._bar(hx, hy, 112, 16, 6 * d, col)
			skin._bar(hx + 2, hy + 2, 108, 14, 5 * d, INK)
			skin._text("CLICK TO CHANGE", hx + 56 + 3 * d, hy + 9, 104, Color.white, false, true)
		var bx = 14 if left else 542
		skin._button(skin._sides[i][0].style_menu_button, bx, 314, 58, "STYLES")
		skin._button(skin._sides[i][0].random_menu_button, bx + 62, 314, 18, "?")

	# Pagination (< 1 / 3 >) centered above GO
	var ax0 = 278
	var ax1 = 339
	skin._button(skin._arrows[0], ax0, 310, 18, "<")
	skin._button(skin._arrows[1], ax1, 310, 18, ">")
	skin._text("%d / %d" % [skin.page + 1, skin.pages], 320, 318, 36, GOLD)

	# YourOnlySelect filter tabs at top-center if installed
	if skin._other:
		var tx = 198
		var tws = [40, 74, 46, 60]
		var labels = ["ALL", "FAVORITES", "BASE", "MODDED"]
		for j in range(4):
			var active = skin.css._filter == skin.FILTERS[j]
			var w = tws[j]
			skin._bar(tx, 25, w, 14, 4, RED if active else (BONE if skin._tabs[j].is_hovered() else Color("424553")))
			if not active:
				skin._bar(tx + 1, 26, w - 2, 12, 4, Color("161820"))
			skin._text(labels[j], tx + w * 0.5 + 2, 32)
			tx += w + 4

	# Subtle bottom strip backdrop (extends full width on ultrawide)
	skin._bar(-pad, 336, 640 + pad * 2, 24, 0, Color(0.04, 0.04, 0.06, 0.90))
