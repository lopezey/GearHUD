extends Node2D
# Authentic Guilty Gear Strive 2.0 visual-only round intro:
#   Phase 1: Versus (P1 top-left -> rotating center gear + P2 bottom-right)
#   Phase 2: Arched DUEL + center-out narrator bar -> crimson "1" slam ->
#            broken gear ring expands & slowly rotates clockwise -> quick fade
#   Phase 3: Clean beat -> LET'S / ROCK! burst with cyan/magenta zigzags,
#            radial impact glow, and expanding broken gear ring.
# Build later phases during Versus, away from the first match frame.

var _vs = Node2D.new()
var _vs_top = Node2D.new()
var _vs_bot = Node2D.new()
var _vs_mid = Node2D.new()
var _vs_gear = Node2D.new()

var _duel = Node2D.new()
var _duel_word = Node2D.new()
var _duel_num = Node2D.new()
var _duel_ring = Node2D.new()
var _duel_bar_line = null
var _duel_fin_l = Node2D.new()
var _duel_fin_r = Node2D.new()
var _duel_narr = Node2D.new()

var _rock = Node2D.new()
var _rock_glow = Node2D.new()
var _rock_ring = Node2D.new()
var _rock_zigs_a = Node2D.new()
var _rock_zigs_b = Node2D.new()
var _rock_text = Node2D.new()

var _elapsed = 0.0
var _fonts = {}
var _duel_built = false
var _rock_built = false
var _p1_name = "P1"
var _p2_name = "P2"

const FONT_DATA = preload("res://ui/PixeloidSans-Bold.ttf")
const INK = "0b0c10"
const RED = "d81b2a"
const CYAN = "12d8cc"
const MAGENTA = "e81c5a"
const P1_COLOR = "aca2ff"
const P2_COLOR = "ff7a81"

const VS_TOP = 97
const VS_BOTTOM = 192
const VS_CENTER = Vector2(320, (VS_TOP + VS_BOTTOM) * 0.5)
const VS_END = 1.40
const DUEL_START = 1.50
const DUEL_NUM_IN = 1.72
const DUEL_RING_IN = 1.88
const DUEL_END = 2.68
const ROCK_START = 2.86
const ROCK_END = 3.54


func setup(p1: String, p2: String) -> void:
	_p1_name = p1.to_upper() if p1.strip_edges() != "" else "P1"
	_p2_name = p2.to_upper() if p2.strip_edges() != "" else "P2"


func _poly(root, pts: PoolVector2Array, color) -> Polygon2D:
	var n = Polygon2D.new()
	n.polygon = pts
	n.color = color if color is Color else Color(color)
	root.add_child(n)
	return n


func _rect(root, x, y, w, h, color) -> Polygon2D:
	return _poly(root, PoolVector2Array([
		Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)
	]), color)


func _word(root, caption, size, x, y, color, outline = 1, max_w = 0.0, align_mode = 0) -> Label:
	var l = Label.new()
	var key = Vector2(size, outline)
	if not _fonts.has(key):
		var f = DynamicFont.new()
		f.font_data = FONT_DATA
		f.size = size
		f.outline_size = outline
		f.outline_color = Color("07080a")
		_fonts[key] = f
	l.add_font_override("font", _fonts[key])
	l.add_color_override("font_color", color if color is Color else Color(color))
	l.text = caption
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	var sz = l.rect_size
	if max_w > 0.0 and sz.x > max_w:
		var sx = max_w / sz.x
		l.rect_scale = Vector2(sx, 1.0)
		sz.x = max_w
	if align_mode < 0:
		l.rect_position = Vector2(x, y)
	elif align_mode > 0:
		l.rect_position = Vector2(x - sz.x, y)
	else:
		l.rect_position = Vector2(x, y) - (sz / 2.0).floor()
	return l


func _ring_poly(r_out: float, r_in: float, start_a: float, end_a: float, steps: int) -> PoolVector2Array:
	var pts = PoolVector2Array()
	for i in range(steps + 1):
		var a = lerp(start_a, end_a, float(i) / float(steps))
		pts.append(Vector2(cos(a), sin(a)) * r_out)
	for i in range(steps, -1, -1):
		var a = lerp(start_a, end_a, float(i) / float(steps))
		pts.append(Vector2(cos(a), sin(a)) * r_in)
	return pts


func _shard(root, cx: float, cy: float, flip_x: float) -> void:
	var raw = [
		Vector2(-24, -22), Vector2(-4, -30), Vector2(8, -18),
		Vector2(2, -6), Vector2(18, 4), Vector2(10, 18),
		Vector2(-8, 12), Vector2(-18, 28), Vector2(-28, 16),
		Vector2(-16, 0), Vector2(-30, -8)
	]
	var pts = PoolVector2Array()
	for p in raw:
		pts.append(Vector2(cx + p.x * flip_x, cy + p.y))
	_poly(root, pts, Color(0.03, 0.03, 0.05, 0.90))


# Build a black silhouette from individual sectors, with tapered broken teeth.
func _gear(root, radius, count, broken = []):
	var step = TAU / count
	for i in range(count):
		var a = i * step - PI / 2
		var ink = Color.black
		var sector = Node2D.new()
		sector.rotation = a
		root.add_child(sector)
		var half = step * 0.505
		var rim = _ring_poly(radius * 0.83, radius * 0.67, -half, half, 8)
		var w = radius * sin(step * 0.24)
		var tooth = PoolVector2Array([
			Vector2(radius * 0.79, -w), Vector2(radius * 0.96, -w * 0.86),
			Vector2(radius, -w * 0.59), Vector2(radius, w * 0.58),
			Vector2(radius * 0.95, w * 0.86), Vector2(radius * 0.79, w)
		])
		if i in broken:
			rim = _ring_poly(radius * 0.81, radius * 0.68, -half, half * 0.56, 7)
			tooth = PoolVector2Array([
				Vector2(radius * 0.72, -w), Vector2(radius * 0.92, -w * 0.57),
				Vector2(radius * 0.89, -w * 0.27), Vector2(radius * 1.13, w * 0.24),
				Vector2(radius * 0.84, w * 0.12), Vector2(radius * 0.72, w * 0.67)
			])
		_poly(sector, tooth, ink)
		_poly(sector, rim, ink)
		if i in broken:
			_rect(sector, radius * 0.88, w * 0.43, 3, 2, ink)
			_rect(sector, radius * 0.96, w * 0.72, 2, 2, ink)


func _build_versus_gear() -> void:
	_vs_gear.position = VS_CENTER
	_gear(_vs_gear, 36.0, 10, [4, 7])
	# Only the teeth rotate. The offset initials stay upright behind Versus.
	_word(_vs_mid, "V", 36, VS_CENTER.x - 8, VS_CENTER.y - 6, Color.black, 0)
	_word(_vs_mid, "S", 36, VS_CENTER.x + 12, VS_CENTER.y + 6, Color.black, 0)
	_word(_vs_mid, "Versus", 20, VS_CENTER.x + 1, VS_CENTER.y, "ffffff", 1, 62.0)


func _build_arched_duel(root: Node2D) -> void:
	# Shared cap line and mirrored outer tips. The D has a narrow inset.
	var letters = [
		[-70,-25, -36,-25, -32,-24, -29,-21, -28,-16, -28,19, -30,24,
		 -36,28, -60,43, -73,53, -65,29, -59,24, -59,-15],
		[-23,-25, -15,-25, -15,10, -11,8, -11,-25, -3,-25, -3,13,
		 -16,22, -21,19, -23,15],
		[3,-25, 23,-25, 23,-16, 11,-16, 11,-8, 24,-6, 18,0,
		 11,-1, 11,7, 23,12, 23,22, 3,14],
		[28,-25, 54,-25, 44,-15, 44,17, 63,25, 73,53, 60,43, 28,24]
	]
	_lettering(root, letters)
	_poly(root, PoolVector2Array([
		Vector2(-44,-16), Vector2(-40,-16), Vector2(-38,-13),
		Vector2(-38,17), Vector2(-44,21)
	]), Color.black)


func _outline_points(coords):
	var pts = PoolVector2Array()
	for i in range(0, coords.size(), 2):
		pts.append(Vector2(coords[i], coords[i + 1]))
	return pts


func _lettering(root, letters):
	for coords in letters:
		var points = _outline_points(coords)
		_poly(root, points, "050509").position = Vector2(2, 3)
		var edge = Line2D.new()
		edge.points = points
		edge.add_point(points[0])
		edge.width = 3
		edge.default_color = Color("060609")
		root.add_child(edge)
		_poly(root, points, Color.white)


func _build_rock_text(root):
	# Two lines with a common center. The outside legs flare past the
	# baseline while the narrow counters keep the middle letters tall.
	_lettering(root, [
		# LET'S
		[-59,-98, -42,-98, -48,-92, -48,-63, -40,-63, -40,-55, -59,-55],
		[-36,-98, -16,-98, -16,-90, -26,-90, -26,-81, -15,-81,
		 -21,-74, -26,-74, -26,-63, -16,-63, -16,-55, -36,-55],
		[-8,-98, 13,-98, 13,-90, 6,-90, 6,-55, -5,-55, -5,-90, -15,-90],
		[16,-98, 25,-98, 25,-90, 18,-84, 20,-91, 16,-91],
		[58,-92, 51,-85, 49,-85, 49,-91, 45,-92, 42,-90, 42,-85,
		 56,-74, 59,-69, 59,-62, 56,-57, 51,-54, 39,-54, 33,-57,
		 30,-62, 38,-70, 40,-70, 40,-64, 43,-62, 47,-62, 48,-65,
		 48,-69, 34,-80, 31,-85, 31,-92, 35,-97, 41,-99, 51,-99],
		# ROCK
		[-199,-96, -115,-72, -101,-66, -90,-55, -86,-42, -86,-18,
		 -90,-8, -102,0, -93,4, -88,13, -88,40, -99,56, -115,60,
		 -115,17, -119,11, -127,9, -127,63, -194,100, -171,51,
		 -166,46, -166,-52, -180,-57],
		[-81,59, -72,48, -77,39, -79,23, -79,-19, -76,-32, -69,-42,
		 -60,-47, -47,-49, -1,-49, -11,-37, -7,-28, -5,-14, -5,26,
		 -8,42, -15,52, -28,58],
		[77,-21, 48,8, 48,-25, 45,-31, 40,-32, 36,-28, 35,-20,
		 35,32, 37,39, 42,41, 47,38, 48,33, 48,19, 78,19, 78,34,
		 74,45, 65,54, 53,58, 32,58, 20,54, 11,46, 6,34, 5,-18,
		 8,-31, 15,-41, 27,-47, 41,-49, 56,-47, 66,-42, 73,-33],
		[85,-69, 114,-79, 114,-19, 131,-84, 197,-97, 171,-71,
		 143,-7, 167,44, 193,100, 127,65, 114,16, 114,61, 78,54, 85,44]
	])
	# Counters, diagonal breaks and flecks are local to the word so they
	# follow the impact zoom and horizontal exit without sliding.
	for cut in [
		[-127,-52, -119,-49, -114,-41, -114,-23, -118,-16, -127,-8],
		[-47,-27, -44,-32, -39,-32, -36,-27, -36,34, -39,40, -44,40, -47,35],
		[-174,50, -144,28, -138,27, -85,-6, -97,5, -112,13, -141,31, -165,53],
		[-144,28, -93,39, -124,35],
		[-80,-12, -53,13, -46,17, -27,36, -21,39, -26,40, -59,11],
		[-61,60, -5,16, -5,19, -49,54],
		[9,47, 43,28, 79,1, 57,21, 42,31, 12,51],
		[85,-9, 123,17, 171,43, 167,46, 110,12, 85,-5],
		[109,61, 157,36, 151,42, 117,61]
	]:
		_poly(root, _outline_points(cut), Color.black)
	for chip in [Vector2(-148,-65), Vector2(-101,-30), Vector2(-62,-32),
			Vector2(-18,6), Vector2(16,-14), Vector2(55,-40), Vector2(97,-29), Vector2(139,-13)]:
		_poly(root, PoolVector2Array([Vector2(-2,-2), Vector2(1,-1),
			Vector2(2,2), Vector2(-1,1)]), Color.black).position = chip


func _build_duel_ring(root: Node2D) -> void:
	_gear(root, 65.0, 9, [0, 3, 5, 6, 8])
	# Interrupted inner race around the number.
	for i in range(6):
		var a = i * TAU / 6
		var ink = Color.black
		_poly(root, _ring_poly(36, 30, a - 0.49, a + 0.42, 10), ink)
		_poly(root, _ring_poly(42, 34, a - 0.20, a + 0.18, 5), ink)


func _build_finial(root: Node2D) -> void:
	_poly(root, PoolVector2Array([
		Vector2(-5, 0), Vector2(0, -4), Vector2(5, 0), Vector2(0, 4)
	]), Color(RED))
	_poly(root, PoolVector2Array([
		Vector2(-2.5, 0), Vector2(0, -2.5), Vector2(2.5, 0), Vector2(0, 2.5)
	]), Color.white)


func _build_rock_ring(root: Node2D) -> void:
	_gear(root, 151.0, 10, [0, 2, 5, 8])


func _add_ribbon(root: Node2D, pts: Array, widths: Array, col: Color) -> void:
	# Tapered graphic lightning/oscilloscope ribbon with sharp miters
	var top = []
	var bot = []
	for i in range(pts.size()):
		var p = pts[i]
		var w = widths[i]
		top.append(Vector2(p.x, p.y - w * 0.5))
		bot.append(Vector2(p.x, p.y + w * 0.5))
	var poly = PoolVector2Array()
	for p in top:
		poly.append(p)
	for i in range(bot.size() - 1, -1, -1):
		poly.append(bot[i])
	_poly(root, poly, col)


func _add_wire(root: Node2D, pts: Array, thickness: float, col: Color) -> void:
	for i in range(pts.size() - 1):
		var p0 = pts[i]
		var p1 = pts[i + 1]
		var d = (p1 - p0).normalized()
		var n = Vector2(-d.y, d.x) * (thickness * 0.5)
		_poly(root, PoolVector2Array([p0 - n, p1 - n, p1 + n, p0 + n]), col)


func _build_rock_zigzags(root: Node2D, alt: bool) -> void:
	# Centered at (0, 0) (placed at 320, 156) so scale.x expands outward and scale.y flattens cleanly.
	var dy = -7.0 if alt else 0.0
	var dy2 = 6.0 if alt else 0.0
	var l_main = [
		Vector2(-332, 12 + dy), Vector2(-302, -30 - dy), Vector2(-276, 28 + dy2),
		Vector2(-238, -22 + dy), Vector2(-206, 18 - dy), Vector2(-174, -8 + dy2), Vector2(-144, 4)
	]
	var l_w = [12.0, 15.0, 14.0, 11.0, 8.0, 5.0, 1.5]
	var l_wire1 = [
		Vector2(-332, -2 + dy2), Vector2(-298, -44 - dy), Vector2(-272, 16 + dy),
		Vector2(-234, -32 + dy2), Vector2(-202, 8 - dy), Vector2(-168, -16 + dy)
	]
	var l_wire2 = [
		Vector2(-328, 26 - dy), Vector2(-300, -14 + dy2), Vector2(-278, 42 - dy),
		Vector2(-236, -10 + dy), Vector2(-208, 28 + dy2), Vector2(-172, 0)
	]
	var r_main = []
	var r_wire1 = []
	var r_wire2 = []
	for p in l_main:
		r_main.append(Vector2(-p.x, p.y))
	for p in l_wire1:
		r_wire1.append(Vector2(-p.x, p.y))
	for p in l_wire2:
		r_wire2.append(Vector2(-p.x, p.y))

	var cyan_fill = Color(0.05, 0.76, 0.72, 0.92)
	var cyan_hi = Color(0.65, 1.0, 0.98, 0.85)
	var mag_fill = Color(0.92, 0.10, 0.32, 0.92)
	var mag_hi = Color(1.0, 0.62, 0.74, 0.85)

	_add_ribbon(root, l_main, l_w, cyan_fill)
	_add_wire(root, l_wire1, 1.6, cyan_hi)
	_add_wire(root, l_wire2, 1.3, cyan_fill)
	_add_ribbon(root, r_main, l_w, mag_fill)
	_add_wire(root, r_wire1, 1.6, mag_hi)
	_add_wire(root, r_wire2, 1.3, mag_fill)


func _ready() -> void:
	name = "GearRoundStart"
	z_index = 20
	add_child(_vs)
	_vs.add_child(_vs_mid)
	_vs_mid.add_child(_vs_gear)
	_vs.add_child(_vs_top)
	_vs.add_child(_vs_bot)

	add_child(_duel)
	_duel.add_child(_duel_ring)
	_duel.add_child(_duel_num)
	_duel.add_child(_duel_word)
	_duel.add_child(_duel_fin_l)
	_duel.add_child(_duel_fin_r)
	_duel.add_child(_duel_narr)

	add_child(_rock)
	_rock.add_child(_rock_glow)
	_rock.add_child(_rock_zigs_a)
	_rock.add_child(_rock_zigs_b)
	_rock.add_child(_rock_ring)
	_rock.add_child(_rock_text)

	# --- PHASE 1: VERSUS ---
	_build_versus_gear()

	_shard(_vs_top, 30, 74, 1.0)
	_word(_vs_top, _p1_name, 36, 32, 58, P1_COLOR, 0, 470.0, -1)
	_word(_vs_top, _p1_name, 36, 30, 56, "ffffff", 0, 470.0, -1)
	_rect(_vs, -640, VS_TOP, 1920, 1, Color(1, 1, 1, 0.88))
	_rect(_vs, -640, VS_BOTTOM, 1920, 1, Color(1, 1, 1, 0.88))
	_word(_vs_top, "PLAYER 1", 9, 30, 101, P1_COLOR, 1, 0.0, -1)
	_rect(_vs_top, 86, 102, 2, 10, Color(1, 1, 1, 0.92))
	_word(_vs_top, "YOUR INPUT BREATHES LIFE INTO THE FIGHT", 9, 94, 101, Color(1, 1, 1, 0.72), 1, 174.0, -1)

	# Reserve the wheel and its entry zoom when fitting the lower name.
	_vs_bot.position.y = VS_BOTTOM - 175
	_shard(_vs_bot, 610, 152, -1.0)
	_word(_vs_bot, _p2_name, 36, 612, 136, P2_COLOR, 0, 244.0, 1)
	_word(_vs_bot, _p2_name, 36, 610, 134, "ffffff", 0, 244.0, 1)
	_word(_vs_bot, "PLAYER 2", 9, 542, 179, P2_COLOR, 1, 0.0, 1)
	_rect(_vs_bot, 484, 180, 2, 10, Color(1, 1, 1, 0.92))
	_word(_vs_bot, "BRIMMING WITH COUNTLESS POSSIBILITY", 9, 477, 179, Color(1, 1, 1, 0.72), 1, 0.0, 1)

	_duel.visible = false
	_rock.visible = false
	_process(0.0)


func _prepare_duel() -> void:
	_duel_built = true
	_duel_word.position = Vector2(320, 74)
	_build_arched_duel(_duel_word)

	_duel_ring.position = Vector2(320, 152)
	_build_duel_ring(_duel_ring)

	_duel_num.position = Vector2(320, 152)
	# Solid black 3D drop shadow + crimson "1" + distressed ink speckles across lower half
	_word(_duel_num, "1", 80, 9, 4, "07080a", 0)
	_word(_duel_num, "1", 80, 5, 0, RED, 3)
	for sp in [Vector2(-6, 12), Vector2(4, 18), Vector2(-2, 24), Vector2(7, 28), Vector2(-8, 30), Vector2(1, 8)]:
		_rect(_duel_num, sp.x + 5, sp.y, 3, 2, Color(0.04, 0.04, 0.05, 0.80))

	# Center-out animated horizontal bar + finials + 3-line narrator text
	_duel_bar_line = _rect(_duel, -134, 0, 268, 1, Color(1, 1, 1, 0.88))
	_duel_bar_line.position = Vector2(320, 218)
	_duel_fin_l.position = Vector2(320, 218)
	_duel_fin_r.position = Vector2(320, 218)
	_build_finial(_duel_fin_l)
	_build_finial(_duel_fin_r)
	_word(_duel_narr, "ARE YOU READY? THE BATTLE BEFORE YOU IS ABOUT TO START.", 9, 320, 227, Color(1, 1, 1, 0.78), 1)
	_word(_duel_narr, "HOWEVER, THERE IS NOTHING TO FEAR... HAVE HOPE.", 9, 320, 236, Color(1, 1, 1, 0.68), 1)
	_word(_duel_narr, "BELIEVE IN VICTORY.", 9, 320, 245, Color(1, 1, 1, 0.62), 1)

	_duel_num.visible = false
	_duel_ring.visible = false


func _prepare_rock() -> void:
	_rock_built = true
	_rock_glow.position = Vector2(320, 146)
	_poly(_rock_glow, _ring_poly(112.0, 0.0, 0.0, TAU, 28), Color(0.95, 0.35, 0.58, 0.24))
	_poly(_rock_glow, _ring_poly(70.0, 0.0, 0.0, TAU, 24), Color(1.0, 0.85, 0.92, 0.32))
	_rock_zigs_a.position = Vector2(320, 156)
	_rock_zigs_b.position = Vector2(320, 156)
	_build_rock_zigzags(_rock_zigs_a, false)
	_build_rock_zigzags(_rock_zigs_b, true)
	_rock_zigs_b.visible = false
	_rock_ring.position = Vector2(320, 154)
	_build_rock_ring(_rock_ring)

	_rock_text.position = Vector2(320, 154)
	_build_rock_text(_rock_text)


func _process(delta: float) -> void:
	_elapsed += delta
	if not _duel_built and _elapsed >= 0.35:
		_prepare_duel()
	if not _rock_built and _elapsed >= 0.85:
		_prepare_rock()
	_vs.visible = _elapsed < VS_END
	_duel.visible = _elapsed >= DUEL_START and _elapsed < DUEL_END
	_rock.visible = _elapsed >= ROCK_START

	if _vs.visible:
		var t1 = min(1.0, _elapsed / 0.16)
		_vs_top.position.x = -round(160.0 * pow(1.0 - t1, 3))
		_vs_top.modulate.a = min(1.0, t1 * 3.0)

		var t2 = clamp((_elapsed - 0.18) / 0.16, 0.0, 1.0)
		_vs_bot.position.x = round(160.0 * pow(1.0 - t2, 3))
		_vs_bot.modulate.a = min(1.0, t2 * 3.0)

		var tm = clamp((_elapsed - 0.12) / 0.16, 0.0, 1.0)
		var zoom = 1.0 + 0.10 * pow(1.0 - tm, 2)
		_vs_mid.scale = Vector2.ONE * zoom
		_vs_mid.position = VS_CENTER * (1.0 - zoom)
		_vs_mid.modulate.a = min(1.0, tm * 3.5)
		_vs_gear.rotation = _elapsed * 0.65
		_vs.modulate.a = clamp((VS_END - _elapsed) / 0.10, 0.0, 1.0)

	elif _duel.visible:
		var dt = _elapsed - DUEL_START
		# 1. Arched DUEL slams down slightly from oversized + bar draws outward from center
		var tw = min(1.0, dt / 0.12)
		var wz = 1.0 + 0.24 * pow(1.0 - tw, 3)
		_duel_word.scale = Vector2.ONE * wz
		_duel_word.position.y = 74.0 - 8.0 * pow(1.0 - tw, 2)
		var tb = min(1.0, dt / 0.14)
		var ease_b = 1.0 - pow(1.0 - tb, 3)
		_duel_bar_line.scale.x = ease_b
		_duel_fin_l.position.x = 320.0 - 136.0 * ease_b
		_duel_fin_r.position.x = 320.0 + 136.0 * ease_b
		_duel_narr.modulate.a = min(1.0, dt / 0.16)

		# 2. Crimson "1" slams in alone (~12 frames after DUEL)
		_duel_num.visible = _elapsed >= DUEL_NUM_IN
		if _duel_num.visible:
			var nt = min(1.0, (_elapsed - DUEL_NUM_IN) / 0.10)
			_duel_num.scale = Vector2.ONE * (1.0 + 0.45 * pow(1.0 - nt, 3))
			_duel_num.modulate.a = min(1.0, nt * 4.5)

		# 3. Broken gear ring expands radially AFTER "1" settles and rotates clockwise during hold
		_duel_ring.visible = _elapsed >= DUEL_RING_IN
		if _duel_ring.visible:
			var rt = _elapsed - DUEL_RING_IN
			var re = min(1.0, rt / 0.12)
			_duel_ring.scale = Vector2.ONE * (0.68 + 0.32 * (1.0 - pow(1.0 - re, 3)))
			_duel_ring.rotation = rt * 0.28
			_duel_ring.modulate.a = min(1.0, re * 4.0)

		# Crisp opacity fade-out across ~4 frames at DUEL_END
		_duel.modulate.a = min(1.0, tw * 4.0) * clamp((DUEL_END - _elapsed) / 0.08, 0.0, 1.0)

	elif _rock.visible:
		var rt = _elapsed - ROCK_START
		var dur = ROCK_END - ROCK_START
		var exit_start = dur - 0.09
		# 1. Initial impact slam (0..0.06s), then steady hold until exit_start (~0.59s)
		var slam = min(1.0, rt / 0.06)
		var impact_zoom = 1.0 + 0.24 * pow(1.0 - slam, 2)
		_rock_glow.modulate.a = clamp(1.0 - rt / 0.22, 0.0, 1.0)
		# 2. Cyan/magenta lightning: bursts on impact for ~0.18s, expands outward while flattening into horizontal streaks, then vanishes completely before hold
		var zapping = rt < 0.19
		var zp = clamp(rt / 0.19, 0.0, 1.0)
		var zap_step = int(floor(rt / 0.04))
		var use_b = (zap_step % 2) == 1
		var z_scale = Vector2(0.92 + 0.34 * zp, max(0.06, 1.0 - pow(zp, 1.5) * 0.94))
		var zap_a = clamp((0.19 - rt) / 0.05, 0.0, 1.0)
		_rock_zigs_a.visible = zapping and not use_b
		_rock_zigs_b.visible = zapping and use_b
		_rock_zigs_a.scale = z_scale
		_rock_zigs_b.scale = z_scale
		_rock_zigs_a.modulate.a = zap_a
		_rock_zigs_b.modulate.a = zap_a
		# 3. Black gear ring forms quickly (0.02..0.07s), holds steady, dissolves first on exit
		var ring_in = clamp((rt - 0.02) / 0.05, 0.0, 1.0)
		var ring_out = clamp((exit_start + 0.03 - rt) / 0.03, 0.0, 1.0) if rt >= exit_start else 1.0
		_rock_ring.scale = Vector2.ONE * (0.86 + 0.14 * ring_in)
		_rock_ring.modulate.a = ring_in * ring_out
		# 4. LET'S ROCK! text holds locked, then squashes vertically & stretches horizontally into razor-thin streaks on exit
		if rt < exit_start:
			_rock_text.scale = Vector2.ONE * impact_zoom
			_rock_text.modulate.a = min(1.0, slam * 6.0)
		else:
			var ep = clamp((rt - exit_start) / 0.09, 0.0, 1.0)
			_rock_text.scale = Vector2(1.0 + ep * 1.45, max(0.03, 1.0 - ep * 0.97))
			_rock_text.modulate.a = clamp(1.0 - pow(ep, 2.0), 0.0, 1.0)

	if _elapsed >= ROCK_END:
		queue_free()
