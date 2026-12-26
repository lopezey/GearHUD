extends Reference

const NAME_WIDTH = [0, 42.0, 44.0, 0, 46.0]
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
const METAL = [Color("a8834f"), Color("5a4229")]
const METAL_EMPTY = [Color("41342a"), Color("2a211b")]
const FIELD = Color("5a3324")
const FIELD_EMPTY = Color("15110f")
const FIELD_P1 = Color("5b4fa8")
const FIELD_P2 = Color("a8404a")
const STEEL = [Color("8b8e97"), Color("3f4148")]
const STEEL_EMPTY = [Color("45474e"), Color("24252a")]
const PLATE = Color("33353c")
const PLATE_EMPTY = Color("1b1c20")

var style = 1
var centers = [Vector2(22, -12), Vector2(-22, -12)]
var art_size = Vector2(164, 178)
var picks_at = [Rect2(8, 40, 170, 268), Rect2(462, 40, 170, 268)]
var buttons_at = [Vector2(14, 314), Vector2(542, 314)]
var portraits_at = [Vector2(56, 148), Vector2(520, 148)]
var roster_at = Rect2(176, 24, 288, 284)
var wheel_at = Rect2(140, 24, 360, 301)
var colors = []
var middle = 166.0
var _by = 1.0
var _marks = []
var slots = []
var _bg_polys = []
var _core_outer = PoolVector2Array()
var _core_inner = PoolVector2Array()
var _core_arcs = []
var _xl_font = null
var _board = null
var _paints = []


class Board extends Node2D:
	var shapes = []

	func _draw() -> void:
		for shape in shapes:
			draw_colored_polygon(shape[0], shape[1])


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


func _paint_board(paints: Array) -> void:
	if paints == _paints:
		return
	_paints = paints
	var shapes = _bg_polys.duplicate()
	for j in range(slots.size()):
		var s = slots[j]
		var paint = paints[j]
		shapes.append([s.outer, paint[1]])
		shapes.append([s.lit, paint[0]])
		shapes.append([s.inner, paint[2]])
		if paint[3] and j < _marks.size():
			for stroke in _marks[j]:
				shapes.append([stroke, colors[1][1]])
	_board.shapes = shapes
	_board.update()


func _lit_edges(outer: PoolVector2Array, inner: PoolVector2Array) -> PoolVector2Array:
	return PoolVector2Array([outer[4], outer[5], outer[0], outer[1], inner[1], inner[0], inner[5], inner[4]])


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
	_marks.clear()
	_by = 0.92 if skin._other else 1.0
	middle = 175.0 if skin._other else 166.0
	_build()
	_paints = []
	_board = Board.new()
	_board.show_behind_parent = true
	skin.add_child(_board)


func _build() -> void:
	if style == 1:
		colors = [STEEL, STEEL_EMPTY, PLATE, PLATE_EMPTY]
		_build_ggxx()
	else:
		colors = [METAL, METAL_EMPTY, FIELD, FIELD_EMPTY]
		_build_xrd()


func _build_ggxx() -> void:
	var c = Vector2(320.0, middle)
	var r_in = round(36.0 * _by)
	var r_mid = round(79.0 * _by)
	var r_out = round(129.0 * _by)
	_bg_polys.append([PoolVector2Array([Vector2(248, 22), Vector2(392, 22), Vector2(410, 170), Vector2(230, 170)]), INK])
	for t in range(8):
		var a = TAU * (float(t) + 0.5) / 8.0
		_bg_polys.append([_ring_arc(c.x, c.y, r_out, r_out + 9, a - 0.13, a + 0.13, 3), INK])
		_bg_polys.append([_ring_arc(c.x, c.y, r_out, r_out + 8, a - 0.12, a + 0.12, 3), STEEL[1]])
		_bg_polys.append([_ring_arc(c.x, c.y, r_out + 6, r_out + 8, a - 0.12, a + 0.12, 3), STEEL[0]])
	_bg_polys.append([_circle(c.x, c.y, r_out + 5, 64), INK])
	_bg_polys.append([_circle(c.x, c.y, r_out + 4, 64), Color("5d6068")])
	_bg_polys.append([_circle(c.x, c.y, r_out + 2, 64), Color("121317")])
	_bg_polys.append([_ring_arc(c.x, c.y, r_mid - 2, r_mid, 0, TAU, 48), Color("5d6068")])
	for ring in [[16, r_mid + 1, r_out, 0.022, 5, 30], [8, r_in + 3, r_mid - 3, 0.04, 6, 30]]:
		for i in range(ring[0]):
			var a0 = -PI * 0.5 + TAU * float(i) / ring[0] + ring[3]
			var a1 = -PI * 0.5 + TAU * float(i + 1) / ring[0] - ring[3]
			var way = Vector2(1, 0).rotated((a0 + a1) * 0.5)
			var pos = c + way * (ring[1] + ring[2]) * 0.5
			var outer = _ring_arc(c.x, c.y, ring[1], ring[2], a0, a1, ring[4])
			var lit = Geometry.intersect_polygons_2d(outer, Transform2D(0.0, Vector2(-2, -2)).xform(outer))
			slots.append({
				"pos": pos,
				"outer": outer,
				"lit": lit[0] if lit.size() > 0 else outer,
				"inner": _ring_arc(c.x, c.y, ring[1] + 2.5, ring[2] - 2.5, a0 + 2.5 / ring[2], a1 - 2.5 / ring[2], ring[4]),
				"tag": pos + Vector2(10, -11),
				"hit": Vector2(ring[5], ring[5]),
			})
			var side = way.rotated(PI * 0.5)
			_marks.append([_seg(pos - way * 7 - side * 7, pos + way * 7 + side * 7, 3.0), _seg(pos - way * 7 + side * 7, pos + way * 7 - side * 7, 3.0)])
	_core_outer = _circle(c.x, c.y, r_in + 2, 40)
	_core_inner = _circle(c.x, c.y, 13, 24)
	_core_arcs = [
		[_ring_arc(c.x, c.y, r_in - 1, r_in + 1, 0, TAU, 40), Color("5d6068")],
		[_ring_arc(c.x, c.y, 15, 17, 0, TAU, 32), TEAL],
	]


func _draw_around(skin, text: String, r: float, color: Color) -> void:
	var c = Vector2(320.0, middle)
	for i in range(text.length()):
		var turn = TAU * float(i) / text.length() - PI * 0.5
		if text[i] != " ":
			skin._text_at(text[i], c + Vector2(cos(turn), sin(turn)) * r, turn + PI * 0.5, 0, 0, 0, color, false, false, skin._small)


func _build_xrd() -> void:
	var cx = 320.0
	var cy = middle
	var hr = round(25.0 * _by)
	_bg_polys.append([PoolVector2Array([Vector2(236, 21), Vector2(404, 21), Vector2(420, 170), Vector2(220, 170)]), INK])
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
		var y = cy + (r_idx - 3) * round(38.0 * _by)
		for col in rows[r_idx]:
			var x = cx + col * 44.5 * _by
			slots.append({
				"pos": Vector2(x, y),
				"outer": _hex(x, y, hr),
				"inner": _hex(x, y, hr - 3.0),
				"lit": _lit_edges(_hex(x, y, hr), _hex(x, y, hr - 3.0)),
				"tag": Vector2(x, y - hr + 4),
				"hit": Vector2(36, 36),
			})
	for plate in [[hr + 4.0, INK]]:
		for s in slots + [{"pos": Vector2(cx, cy)}]:
			_bg_polys.append([_hex(s.pos.x, s.pos.y, plate[0]), plate[1]])
	_core_outer = _hex(cx, cy, hr + 2.0)
	_core_inner = _hex(cx, cy, hr - 2.0)
	_core_arcs = []


func _slot_of(j: int, total: int) -> int:
	if style != 1:
		return j
	var outside = total - int(round(total / 3.0))
	if j < outside:
		return int(16 - outside / 2 + j) % 16
	return 16 + int(8 - (total - outside) / 2 + j - outside) % 8


func place_roster(skin, entries: Array) -> void:
	var scroll = skin.css.scroll_container
	skin._place(scroll, roster_at.position.x, roster_at.position.y, roster_at.size.x, roster_at.size.y)
	var total = min(slots.size(), entries.size() - skin.page * slots.size())
	for idx in range(entries.size()):
		var b = entries[idx]
		var j = idx - skin.page * slots.size()
		if j < 0 or j >= total:
			skin._apply_value(b, "rect_position", Vector2(-2000, -2000))
			skin.spot(b, b.rect_size, Vector2(-2000, -2000))
			continue
		var at = _slot_of(j, total)
		var s = slots[at]
		skin._save(b, "rect_position")
		skin._apply_value(b, "rect_scale", s.hit / b.rect_size)
		b.rect_global_position = skin.to_global((s.pos - s.hit * 0.5).round())
		skin.spot(b, s.hit, b.rect_global_position)
		skin.cards.append([b, s.pos.x, s.pos.y, at])


func _draw_xl(skin, text: String, cx: float, cy: float, shadow: Color, max_w: float) -> void:
	if text == "":
		return
	var width = _xl_font.get_string_size(text).x
	if width * 0.7 > max_w:
		skin.banner_name(text, cx, cy, max_w, Color.white, true, false)
		return
	var factor = min(1.0, max_w / max(1.0, width))
	var base = Vector2(round(cx - width * factor * 0.5), round(cy + _xl_font.get_ascent() - _xl_font.get_height() * 0.5))
	skin.draw_set_transform(base + Vector2(2, 2), 0, Vector2(factor, 1))
	skin.draw_string(_xl_font, Vector2.ZERO, text, shadow)
	skin.draw_set_transform(base, 0, Vector2(factor, 1))
	skin.draw_string(_xl_font, Vector2.ZERO, text, Color.white)
	skin.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _room(s: Dictionary) -> float:
	if not s.has("room"):
		var across = _reach(s.inner, Vector2(s.pos.x, s.pos.y + _foot(s) + 1.0), true)
		s.room = max(NAME_WIDTH[style], 2.0 * min(s.pos.x - across.x, across.y - s.pos.x) - 2.0)
	return s.room


func draw_screen(skin, picks: Array, showns: Array, wms: Array) -> void:
	_draw_header(skin)
	_draw_slots(skin, picks)
	_draw_center(skin)
	_draw_sides(skin, showns, wms)
	for i in [0, 1]:
		skin._button(skin._sides[i][0].style_menu_button, buttons_at[i].x, buttons_at[i].y, 58, "STYLES")
		skin._button(skin._sides[i][0].random_menu_button, buttons_at[i].x + 62, buttons_at[i].y, 18, "?")
	_draw_pages(skin)


func _draw_header(skin) -> void:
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


func _foot(s: Dictionary) -> float:
	return s.get("foot", 1 if style == 1 else 3)


func _reach(shape: PoolVector2Array, at: Vector2, along_x: bool) -> Vector2:
	var out = Vector2(INF, -INF)
	for i in range(shape.size()):
		var a = shape[i]
		var b = shape[(i + 1) % shape.size()]
		if not along_x:
			a = Vector2(a.y, a.x)
			b = Vector2(b.y, b.x)
		var line = at.y if along_x else at.x
		if (a.y <= line) != (b.y <= line):
			var x = a.x + (b.x - a.x) * (line - a.y) / (b.y - a.y)
			out = Vector2(min(out.x, x), max(out.y, x))
	return out


func _view(s: Dictionary, named: bool) -> Rect2:
	var key = "view_named" if named else "view"
	if not s.has(key):
		var tall = _reach(s.inner, s.pos, false)
		if named:
			tall.y = s.pos.y + _foot(s)
		tall.x += 1.0
		var across = _reach(s.inner, Vector2(s.pos.x, (tall.x + tall.y) * 0.5), true)
		s[key] = Rect2(across.x, tall.x, across.y - across.x, tall.y - tall.x)
	return s[key]


func _draw_slots(skin, picks: Array) -> void:
	var badges = []
	var paints = []
	var said = []
	var card_map = {}
	for card in skin.cards:
		card_map[card[3]] = card[0]
	for j in range(slots.size()):
		var s = slots[j]
		var b = card_map.get(j)
		if b == null or not is_instance_valid(b):
			paints.append([colors[1][0], colors[1][1], colors[3], true])
			continue
		var tag = ""
		for i in [0, 1]:
			if picks[i] == b.name:
				tag += str(i + 1)
		var gone = tag == "" and skin.missing(b)
		var hot = not gone and (b.is_hovered() or b.has_focus())
		var border = skin.side_tint(skin.css.current_player - 1)
		if tag != "":
			border = P1_COL if tag.begins_with("1") else P2_COL
		var lit = tag != "" or hot
		var first = tag.begins_with("1") if tag != "" else skin.css.current_player == 1
		var metal = [Color.white if hot else border, border] if lit else colors[1] if gone else colors[0]
		paints.append([metal[0], metal[1], (FIELD_P1 if first else FIELD_P2) if lit else colors[3] if gone else colors[2], false])
		var figure = b.get_node_or_null("CCFigureClip/Figure") if skin._other else null
		var icon = figure if figure != null else b.get_node_or_null("ClipContents/TextureRect")
		if icon != null and icon.texture != null:
			var tint = skin.GONE if gone else Color.white
			tint.a *= b.modulate.a * (figure.self_modulate.a if figure != null else 1.0)
			skin.draw_head(icon.texture, s.inner, _view(s, skin.names), tint, s.get("by", 1.0))
		var prompt = b.get_node_or_null("CharSelectOptionsPrompt")
		if prompt != null and prompt.visible:
			skin._draw_codex_prompt(prompt, s.pos.x, s.pos.y - 17)
			continue
		if skin.names:
			var top = _foot(s)
			if not s.has("plate"):
				s.plate = Geometry.intersect_polygons_2d(s.inner, PoolVector2Array([s.pos + Vector2(-40, top), s.pos + Vector2(40, top), s.pos + Vector2(40, 40), s.pos + Vector2(-40, 40)]))
			for foot in s.plate:
				skin.draw_colored_polygon(foot, Color(0.04, 0.04, 0.05, 0.82))
			var ink = Color("5a5d68") if gone else skin.side_tint(skin.css.current_player - 1) if hot else Color.white
			said.append([b.text, s.pos.x, round(s.pos.y + top + s.get("text", 6)), _room(s), ink])
		if tag != "":
			badges.append([s, tag])
	_paint_board(paints)
	for n in said:
		skin.draw_name(n[0], n[1], n[2], n[3], n[4])
	for badge in badges:
		var s = badge[0]
		var tag = badge[1]
		for k in range(tag.length()):
			var ch = tag[k]
			var p1_t = (ch == "1")
			var tc = P1_COL if p1_t else P2_COL
			var tp = s.tag + Vector2(-8 + k * 14 if tag.length() > 1 else 0, 0)
			skin._bar(tp.x - 6, tp.y - 5, 12, 10, 2, tc)
			skin._text(ch, tp.x + 1, tp.y, 11, INK, false, true)


func _draw_center(skin) -> void:
	var rnd_hot = skin.search.random_button.is_hovered() or skin.search.random_button.has_focus()
	if style == 1:
		skin.draw_colored_polygon(_core_outer, Color("090b10"))
		for arc in _core_arcs:
			skin.draw_colored_polygon(arc[0], Color.white if rnd_hot else arc[1])
		skin.draw_colored_polygon(_core_inner, TEAL if rnd_hot else Color("0c2624"))
		_draw_around(skin, "RANDOM AREA RANDOM AREA ", 26.0 * _by, Color.white if rnd_hot else TEAL)
	else:
		skin.draw_colored_polygon(_core_outer, GOLD if rnd_hot else RED)
		skin.draw_colored_polygon(_core_inner, RED if rnd_hot else Color("3a1218"))
		skin._text("?", 320, middle - 2, 24, Color.white, true, true)
		skin._text("RND", 320, middle + 12, 34, GOLD)


func _draw_sides(skin, showns: Array, wms: Array) -> void:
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
			var tall = 5 if skin.strive else 0
			skin._bar(4 if left else 476, 276 - tall, 160, 28 + tall, 10 * d, INK)
			skin._bar(4 if left else 476, 302, 160, 3, 2 * d, col)
			skin._text("PLAYER " + str(i + 1), 40 if left else 600, 282 - tall, 70, col, false, true)
			if wms[i] != null and wms[i][0] != null:
				skin._banner_wordmark(wms[i][0], nx, 294)
			else:
				skin.banner_name(showns[i].to_upper(), nx, 292 if skin.strive else 294, 144, Color.white)
		if skin.hint(i):
			var hx = 14 if left else 514
			var hy = 256 if style == 1 else 248
			skin._bar(hx, hy, 112, 16, 6 * d, col)
			skin._bar(hx + 2, hy + 2, 108, 14, 5 * d, INK)
			skin._text("CLICK TO CHANGE", hx + 56 + 3 * d, hy + 9, 104, Color.white, false, true)


func _draw_pages(skin) -> void:
	var pad = max(0.0, skin.position.x)
	var ax0 = 278
	var ax1 = 339
	skin._button(skin._arrows[0], ax0, 310, 18, "<")
	skin._button(skin._arrows[1], ax1, 310, 18, ">")
	skin._text("%d / %d" % [skin.page + 1, skin.pages], 320, 318, 36, GOLD)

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

	skin._bar(-pad, 336, 640 + pad * 2, 24, 0, Color(0.04, 0.04, 0.06, 0.90))
