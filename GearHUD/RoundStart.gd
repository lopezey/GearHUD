extends Node2D
# Authentic Guilty Gear Strive-style visual-only round intro:
#   Phase 1: Versus (P1 top-left -> center rotating gear + P2 bottom-right)
#   Phase 2: DUEL -> distressed black ink gear ring + crimson "1" + narrator bar
#   Phase 3: Stacked LET'S / ROCK! with fractured slash + giant black ink gear burst
# Zero input capture or match timers; all geometry is built once in _ready().

var _vs = Node2D.new()
var _vs_top = Node2D.new()
var _vs_bot = Node2D.new()
var _vs_mid = Node2D.new()
var _vs_gear = Node2D.new()
var _duel = Node2D.new()
var _duel_num = Node2D.new()
var _rock = Node2D.new()
var _rock_ring = Node2D.new()
var _elapsed = 0.0
var _p1_name = "P1"
var _p2_name = "P2"

const FONT_DATA = preload("res://ui/PixeloidSans-Bold.ttf")
const CUT_SHADER = preload("res://GearHUD/cut.gdshader")
const BONE = "f4f1e8"
const INK = "0b0c10"
const GOLD = "ffd415"
const RED = "d81b2a"
const PINK = "e03e6b"
const P1_COLOR = "aca2ff"
const P2_COLOR = "ff7a81"

const VS_END = 1.45
const DUEL_START = 1.55
const DUEL_NUM_IN = 1.82
const DUEL_END = 2.48
const ROCK_START = 2.54
const ROCK_END = 3.30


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
	var f = DynamicFont.new()
	f.font_data = FONT_DATA
	f.size = size
	f.outline_size = outline
	f.outline_color = Color("07080a")
	l.add_font_override("font", f)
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


func _gear_poly(teeth: int, r_outer: float, r_root: float) -> PoolVector2Array:
	var pts = PoolVector2Array()
	var step = TAU / float(teeth)
	for i in range(teeth):
		var a = i * step
		pts.append(Vector2(cos(a - step * 0.24), sin(a - step * 0.24)) * r_root)
		pts.append(Vector2(cos(a - step * 0.16), sin(a - step * 0.16)) * r_outer)
		pts.append(Vector2(cos(a + step * 0.16), sin(a + step * 0.16)) * r_outer)
		pts.append(Vector2(cos(a + step * 0.24), sin(a + step * 0.24)) * r_root)
	return pts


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
	# Jagged black ink/gear fragment framing the outer corner of P1/P2 names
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


func _build_versus_gear() -> void:
	_vs_gear.position = Vector2(320, 136)
	_poly(_vs_gear, _gear_poly(6, 44.0, 33.0), Color("0b0c10"))
	_poly(_vs_gear, _gear_poly(6, 42.0, 31.0), Color("262a35"))
	_poly(_vs_gear, _ring_poly(21.0, 0.0, 0.0, TAU, 24), Color(0.05, 0.06, 0.08, 0.78))
	_poly(_vs_gear, _ring_poly(27.0, 22.0, 0.20, 2.40, 18), Color("d93b6b"))
	_poly(_vs_gear, _ring_poly(27.0, 22.0, 3.30, 5.25, 16), Color("586070"))


func _build_duel_ring(root: Node2D) -> void:
	# Distressed broken gear ring behind the crimson "1" (readable on both dark & bright stages)
	var ink = Color(0.11, 0.13, 0.17, 0.94)
	var edge = Color(0.24, 0.27, 0.34, 0.85)
	var bleed = Color(0.48, 0.07, 0.12, 0.88)
	_poly(root, _ring_poly(55.0, 38.0, -0.85, 0.95, 14), bleed)
	_poly(root, _ring_poly(53.0, 35.0, 0.35, 2.35, 18), ink)
	_poly(root, _ring_poly(51.0, 37.0, 2.65, 4.35, 16), ink)
	_poly(root, _ring_poly(54.0, 39.0, 4.75, 5.95, 12), ink)
	_poly(root, _ring_poly(53.0, 51.0, 0.35, 2.35, 18), edge)
	_poly(root, _ring_poly(51.0, 49.0, 2.65, 4.35, 16), edge)
	# Outer broken gear teeth
	for a in [-2.6, -1.9, -0.45, 0.35, 1.35, 2.15, 2.9]:
		_poly(root, _ring_poly(61.0, 49.0, a - 0.14, a + 0.14, 3), ink)
	# Sharp ink spikes slashing through the ring
	_poly(root, PoolVector2Array([
		Vector2(-78, 18), Vector2(-36, -2), Vector2(-32, 6), Vector2(-72, 24)
	]), ink)
	_poly(root, PoolVector2Array([
		Vector2(28, -56), Vector2(46, -42), Vector2(36, -34), Vector2(20, -48)
	]), ink)
	_poly(root, PoolVector2Array([
		Vector2(-18, -64), Vector2(-10, -40), Vector2(-18, -38), Vector2(-24, -60)
	]), ink)
	# Subtle inner gear ring
	_poly(root, _ring_poly(31.0, 27.0, 0.1, 2.7, 16), edge)
	_poly(root, _ring_poly(31.0, 27.0, 3.2, 5.8, 16), edge)


func _build_rock_ring(root: Node2D) -> void:
	# Broken charcoal/crimson ink gear ring bursting behind LET'S ROCK! (kept clear of top HUD)
	var ink = Color(0.11, 0.13, 0.17, 0.90)
	var rim = Color(0.65, 0.12, 0.24, 0.72)
	_poly(root, _ring_poly(96.0, 80.0, 0.18, 2.95, 24), ink)
	_poly(root, _ring_poly(98.0, 82.0, 3.35, 6.08, 24), ink)
	_poly(root, _ring_poly(82.0, 79.0, 0.18, 2.95, 24), rim)
	_poly(root, _ring_poly(84.0, 81.0, 3.35, 6.08, 24), rim)
	for i in range(8):
		var a = i * (TAU / 8.0) + 0.25
		_poly(root, _ring_poly(108.0, 93.0, a - 0.14, a + 0.14, 3), ink)
	# Side slashes (staying well below the top HUD)
	_poly(root, PoolVector2Array([
		Vector2(-210, -42), Vector2(-96, -24), Vector2(-102, -12), Vector2(-216, -28)
	]), ink)
	_poly(root, PoolVector2Array([
		Vector2(210, -38), Vector2(96, -20), Vector2(102, -8), Vector2(216, -24)
	]), ink)


func _ready() -> void:
	name = "GearRoundStart"
	z_index = 20
	add_child(_vs)
	_vs.add_child(_vs_mid)
	_vs_mid.add_child(_vs_gear)
	_vs.add_child(_vs_top)
	_vs.add_child(_vs_bot)
	add_child(_duel)
	_duel.add_child(_duel_num)
	add_child(_rock)
	_rock.add_child(_rock_ring)

	# --- PHASE 1: VERSUS ---
	_build_versus_gear()
	_word(_vs_mid, "Versus", 27, 320, 136, "ffffff", 2)

	# Top-left P1
	_shard(_vs_top, 30, 74, 1.0)
	_word(_vs_top, _p1_name, 36, 32, 58, P1_COLOR, 0, 330.0, -1)
	_word(_vs_top, _p1_name, 36, 30, 56, "ffffff", 0, 330.0, -1)
	_rect(_vs_top, -640, 97, 1920, 1, Color(1, 1, 1, 0.88))
	_word(_vs_top, "PLAYER 1", 9, 30, 101, P1_COLOR, 1, 0.0, -1)
	_rect(_vs_top, 86, 102, 2, 10, Color(1, 1, 1, 0.92))
	_word(_vs_top, "YOUR INPUT BREATHES LIFE INTO THE FIGHT", 9, 94, 101, Color(1, 1, 1, 0.72), 1, 0.0, -1)

	# Bottom-right P2 (kept cleanly above the DI wheel and fighter toggles)
	_shard(_vs_bot, 610, 152, -1.0)
	_word(_vs_bot, _p2_name, 36, 612, 136, P2_COLOR, 0, 330.0, 1)
	_word(_vs_bot, _p2_name, 36, 610, 134, "ffffff", 0, 330.0, 1)
	_rect(_vs_bot, -640, 175, 1920, 1, Color(1, 1, 1, 0.88))
	_word(_vs_bot, "PLAYER 2", 9, 610, 179, P2_COLOR, 1, 0.0, 1)
	_rect(_vs_bot, 552, 180, 2, 10, Color(1, 1, 1, 0.92))
	_word(_vs_bot, "BRIMMING WITH COUNTLESS POSSIBILITY", 9, 545, 179, Color(1, 1, 1, 0.72), 1, 0.0, 1)

	# --- PHASE 2: DUEL -> DUEL 1 ---
	_duel_num.position = Vector2(320, 152)
	_build_duel_ring(_duel_num)
	_word(_duel_num, "1", 78, 2, 2, "07080a", 0)
	_word(_duel_num, "1", 78, 0, 0, RED, 3)

	# Crisp stacked DUEL above the broken gear ring
	_word(_duel, "DUEL", 54, 320, 74, Color("a8e8f8"), 0)
	_word(_duel, "DUEL", 54, 320, 72, "ffffff", 2)

	# Bottom narrator rule with ornate diamond finials
	_rect(_duel, 188, 222, 264, 1, Color(1, 1, 1, 0.85))
	for fx in [186, 454]:
		_poly(_duel, PoolVector2Array([
			Vector2(fx - 4, 222), Vector2(fx, 218), Vector2(fx + 4, 222), Vector2(fx, 226)
		]), Color(RED))
		_poly(_duel, PoolVector2Array([
			Vector2(fx - 2, 222), Vector2(fx, 220), Vector2(fx + 2, 222), Vector2(fx, 224)
		]), Color.white)
	_word(_duel, "ARE YOU READY? THE BATTLE IS ABOUT TO START.", 9, 320, 234, Color(1, 1, 1, 0.72), 1)
	_word(_duel, "BELIEVE IN VICTORY.", 9, 320, 245, Color(1, 1, 1, 0.62), 1)

	# --- PHASE 3: LET'S / ROCK! ---
	_rock_ring.position = Vector2(320, 148)
	_build_rock_ring(_rock_ring)
	# Stacked smaller LET'S above massive slashed ROCK!
	_word(_rock, "LET'S", 36, 322, 86, PINK, 0)
	_word(_rock, "LET'S", 36, 320, 84, "ffffff", 2)
	for sign_ in [-1, 1]:
		var sh = _word(_rock, "ROCK!", 90, 323 + sign_ * 3, 152, PINK, 0)
		var l = _word(_rock, "ROCK!", 90, 320 + sign_ * 3, 148, "ffffff", 3)
		for node in [sh, l]:
			var mat = ShaderMaterial.new()
			mat.shader = CUT_SHADER
			mat.set_shader_param("side", float(sign_))
			mat.set_shader_param("slope", 0.12)
			mat.set_shader_param("gap", 3.5)
			mat.set_shader_param("start", node.rect_size.y * 0.52 + node.rect_size.x * 0.06)
			node.material = mat

	_duel.visible = false
	_duel_num.visible = false
	_rock.visible = false
	_process(0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	_vs.visible = _elapsed < VS_END
	_duel.visible = _elapsed >= DUEL_START and _elapsed < DUEL_END
	_rock.visible = _elapsed >= ROCK_START

	if _vs.visible:
		# P1 slides in immediately; Versus gear + P2 enter 0.20s later
		var t1 = min(1.0, _elapsed / 0.16)
		_vs_top.position.x = -round(160.0 * pow(1.0 - t1, 3))
		_vs_top.modulate.a = min(1.0, t1 * 3.0)

		var t2 = clamp((_elapsed - 0.18) / 0.16, 0.0, 1.0)
		_vs_bot.position.x = round(160.0 * pow(1.0 - t2, 3))
		_vs_bot.modulate.a = min(1.0, t2 * 3.0)

		var tm = clamp((_elapsed - 0.12) / 0.16, 0.0, 1.0)
		var zoom = 1.0 + 0.34 * pow(1.0 - tm, 2)
		_vs_mid.scale = Vector2.ONE * zoom
		_vs_mid.position = Vector2(320, 136) * (1.0 - zoom)
		_vs_mid.modulate.a = min(1.0, tm * 3.5)
		_vs_gear.rotation = _elapsed * 0.65
		_vs.modulate.a = clamp((VS_END - _elapsed) / 0.12, 0.0, 1.0)

	elif _duel.visible:
		var dt = _elapsed - DUEL_START
		var t = min(1.0, dt / 0.12)
		var dz = 1.0 + 0.22 * pow(1.0 - t, 2)
		_duel.scale = Vector2.ONE * dz
		_duel.position = Vector2(320, 120) * (1.0 - dz)
		_duel.modulate.a = min(1.0, t * 4.0) * clamp((DUEL_END - _elapsed) / 0.10, 0.0, 1.0)

		_duel_num.visible = _elapsed >= DUEL_NUM_IN
		if _duel_num.visible:
			var nt = min(1.0, (_elapsed - DUEL_NUM_IN) / 0.11)
			var nz = 1.0 + 0.55 * pow(1.0 - nt, 3)
			_duel_num.scale = Vector2.ONE * nz
			_duel_num.modulate.a = min(1.0, nt * 4.0)

	elif _rock.visible:
		var rt = _elapsed - ROCK_START
		var t = min(1.0, rt / 0.10)
		var zoom = 1.0 + 0.38 * pow(1.0 - t, 2)
		_rock.scale = Vector2.ONE * zoom
		_rock.position = Vector2(320, 140) * (1.0 - zoom)
		_rock_ring.scale = Vector2.ONE * (0.92 + 0.18 * min(1.0, rt / 0.45))
		_rock_ring.rotation = rt * 0.18
		_rock.modulate.a = min(1.0, t * 4.0) * clamp((ROCK_END - _elapsed) / 0.16, 0.0, 1.0)

	if _elapsed >= ROCK_END:
		queue_free()
