extends Node2D
# Authentic Guilty Gear Strive 2.0 visual-only round intro:
#   Phase 1: Versus (P1 top-left -> rotating center gear + P2 bottom-right)
#   Phase 2: Arched DUEL + center-out narrator bar -> crimson "1" slam ->
#            broken gear ring expands & slowly rotates clockwise -> quick fade
#   Phase 3: Clean beat -> LET'S / ROCK! burst with cyan/magenta zigzags,
#            and an expanding broken gear ring.
# With HUD art set to Strive, the gears, lightning and big words come from GearHUD/art.
# Otherwise the words are typed out, with the mod's own gears and lightning.
# Build later phases during Versus, away from the first match frame.

signal called(line)  # when the announcer should speak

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
var _rock_ring = Node2D.new()
var _rock_zaps = []
var _rock_text = Node2D.new()

var strive = false  # the Guilty Gear typeface; set before adding to the tree
var art = false     # the Guilty Gear gears, lightning and words; likewise
var brief = false   # only LET'S ROCK!, for replays
var _elapsed = 0.0
var _duel_built = false
var _rock_built = false
var _p1_name = "P1"
var _p2_name = "P2"

const Art = preload("res://GearHUD/Art.gd")
const RED = "d81b2a"
const GEAR = Color(0.2235, 0.2627, 0.302)  # as the spikes round the clock
const CYAN = Color("14c8be")
const MAGENTA = Color("e81c5a")
const P1_COLOR = "aca2ff"
const P2_COLOR = "ff7a81"

const VS_TOP = 106
const VS_BOTTOM = 192
const VS_CENTER = Vector2(320, (VS_TOP + VS_BOTTOM) * 0.5)
# Long enough to read every line. In a match the first move ends it early.
const VS_END = 2.80
const DUEL_Y = 108.0
const DUEL_START = 2.90
const DUEL_NUM_IN = 3.12
const DUEL_RING_IN = 3.28
const DUEL_END = 4.90
const ROCK_START = 5.08
const ROCK_TIME = 1.10
const ROCK_TIME_BRIEF = 0.68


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


func _word(root, caption, size, x, y, color, outline = 1, max_w = 0.0, align_mode = 0, big = false) -> Label:
	var l = Label.new()
	var font = Art.font(big and strive, size, outline)
	if not big:
		var like = font
		font = Art.small(strive, like)
		if align_mode != 0:
			y += round((like.get_height() - font.get_height()) * 0.5)
	l.add_font_override("font", font)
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


func _build_versus_gear() -> void:
	_vs_gear.position = VS_CENTER
	# Only the gear rotates. The offset initials stay upright behind Versus.
	if art:
		_vs_gear.add_child(Art.sprite("gear_vs"))
		_vs_gear.add_child(Art.sprite("gear_vs_broken"))
		_vs_mid.add_child(Art.sprite("vs", VS_CENTER))
	if strive:
		_word(_vs_mid, "Versus", 32, VS_CENTER.x, VS_CENTER.y, "ffffff", 2, 0.0, 0, true)
	else:
		_word(_vs_mid, "Versus", 18, VS_CENTER.x + 1, VS_CENTER.y, "ffffff", 2)


# Player names sit on their line in either typeface.
func _build_name(root, text: String, x: float, line_y: float, tint: String, max_w: float, align_mode: int) -> void:
	var size = 54 if strive else 36
	var y = line_y - Art.font(strive, size).get_ascent() - (1 if strive else 2)
	var shift = -2 if align_mode > 0 else 2
	_word(root, text, size, x - shift, y + 2, tint, 0, max_w, align_mode, true)
	_word(root, text, size, x, y, "ffffff", 0, max_w, align_mode, true)


# A broken gear for the pixel look. Real shapes instead of a picture, so its edges stay clean
# while it turns. Each piece is [from, to, pushed out], in degrees clockwise from the right.
func _build_gear(root: Node2D, inner: float, outer: float, tip: float, teeth: int, pieces: Array) -> void:
	var step = 360.0 / teeth
	for piece in pieces:
		var pts = PoolVector2Array()
		var last = piece[0]
		pts.append(_spoke(inner, last))
		pts.append(_spoke(lerp(inner, outer, 0.5), last - 3))  # snapped, not cut
		pts.append(_spoke(outer, last))
		for i in range(int(ceil((piece[0] + step * 0.26) / step)), int(floor((piece[1] - step * 0.26) / step)) + 1):
			var mid = i * step
			while last + 5 < mid - step * 0.26:
				last += 5
				pts.append(_spoke(outer, last))
			pts.append(_spoke(outer, mid - step * 0.26))
			pts.append(_spoke(tip, mid - step * 0.18))
			pts.append(_spoke(tip + 1, mid))
			pts.append(_spoke(tip, mid + step * 0.18))
			pts.append(_spoke(outer, mid + step * 0.26))
			last = mid + step * 0.26
		while last + 5 < piece[1]:
			last += 5
			pts.append(_spoke(outer, last))
		pts.append(_spoke(outer, piece[1]))
		pts.append(_spoke(lerp(inner, outer, 0.5), piece[1] - 3))
		pts.append(_spoke(inner, piece[1]))
		last = piece[1]
		while last - 5 > piece[0]:
			last -= 5
			pts.append(_spoke(inner, last))
		_poly(root, pts, GEAR).position = _spoke(piece[2], (piece[0] + piece[1]) * 0.5)


# A long splinter through the break: a point at both ends.
func _build_shard(root: Node2D, angle: float, from: float, to: float, half: float) -> void:
	var wide = lerp(from, to, 0.42)
	var side = _spoke(half, angle + 90)
	_poly(root, PoolVector2Array([_spoke(from, angle), _spoke(wide, angle) + side, _spoke(to, angle), _spoke(wide, angle) - side]), GEAR)


func _spoke(radius: float, degrees: float) -> Vector2:
	return Vector2.RIGHT.rotated(deg2rad(degrees)) * radius


func _build_finial(root: Node2D) -> void:
	_poly(root, PoolVector2Array([
		Vector2(-5, 0), Vector2(0, -4), Vector2(5, 0), Vector2(0, 4)
	]), Color(RED))
	_poly(root, PoolVector2Array([
		Vector2(-2.5, 0), Vector2(0, -2.5), Vector2(2.5, 0), Vector2(0, 2.5)
	]), Color.white)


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
	_rock.add_child(_rock_ring)
	_rock.add_child(_rock_text)

	_duel.visible = false
	_rock.visible = false
	if brief:
		_duel_built = true
		_prepare_rock()
		_elapsed = ROCK_START - 0.001
		_process(0.0)
		return

	# --- PHASE 1: VERSUS ---
	_build_versus_gear()

	_build_name(_vs_top, _p1_name, 30, VS_TOP, P1_COLOR, 470.0, -1)
	_rect(_vs, -640, VS_TOP, 1920, 1, Color(1, 1, 1, 0.88))
	_rect(_vs, -640, VS_BOTTOM, 1920, 1, Color(1, 1, 1, 0.88))
	_word(_vs_top, "PLAYER 1", 9, 30, VS_TOP + 4, P1_COLOR, 1, 0.0, -1)
	_rect(_vs_top, 86, VS_TOP + 5, 2, 10, Color(1, 1, 1, 0.92))
	_word(_vs_top, "YOUR INPUT BREATHES LIFE INTO THE FIGHT", 9, 94, VS_TOP + 4, Color(1, 1, 1, 0.72), 1, 0.0, -1)

	# Reserve the wheel and its entry zoom when fitting the lower name.
	_vs_bot.position.y = VS_BOTTOM - 175
	_build_name(_vs_bot, _p2_name, 610, 175, P2_COLOR, 244.0, 1)
	_word(_vs_bot, "PLAYER 2", 9, 542, 179, P2_COLOR, 1, 0.0, 1)
	_rect(_vs_bot, 484, 180, 2, 10, Color(1, 1, 1, 0.92))
	_word(_vs_bot, "BRIMMING WITH COUNTLESS POSSIBILITY", 9, 477, 179, Color(1, 1, 1, 0.72), 1, 0.0, 1)

	_process(0.0)


# The typed word is taller than the art in the middle, where the "1" comes up to it.
func _duel_y() -> float:
	return DUEL_Y if art else DUEL_Y - 15.0


func _prepare_duel() -> void:
	_duel_built = true
	_duel_word.position = Vector2(320, _duel_y())
	if art:
		_duel_word.add_child(Art.sprite("duel"))
	else:
		_word(_duel_word, "DUEL", 84 if strive else 72, 0, 0, "ffffff", 2, 0.0, 0, true)

	_duel_ring.position = Vector2(320, 164)
	if art:
		_duel_ring.add_child(Art.sprite("gear_duel"))
	else:
		_build_gear(_duel_ring, 54, 64, 77, 10, [[-60, 50, 0], [57, 122, 4], [129, 230, 2]])
		_build_shard(_duel_ring, 198, 28, 98, 5)
		_build_shard(_duel_ring, 54, 34, 112, 6)

	_duel_num.position = Vector2(320, 164)
	# Solid black drop shadow + crimson "1"
	var num_size = 100 if strive else 80
	_word(_duel_num, "1", num_size, 8 if strive else 9, 4, "07080a", 0, 0.0, 0, true)
	_word(_duel_num, "1", num_size, 4 if strive else 5, 0, RED, 3, 0.0, 0, true)

	# Center-out animated horizontal bar + finials + 3-line narrator text
	_duel_bar_line = _rect(_duel, -134, 0, 268, 1, Color(1, 1, 1, 0.88))
	_duel_bar_line.position = Vector2(320, 218)
	_duel_fin_l.position = Vector2(320, 218)
	_duel_fin_r.position = Vector2(320, 218)
	_build_finial(_duel_fin_l)
	_build_finial(_duel_fin_r)
	_word(_duel_narr, "ARE YOU READY? THE BATTLE BEFORE YOU IS ABOUT TO START.", 9, 320, 227, Color(1, 1, 1, 0.78), 1)
	_word(_duel_narr, "HOWEVER, THERE IS NOTHING TO FEAR... HAVE HOPE.", 9, 320, 239 if strive else 236, Color(1, 1, 1, 0.68), 1)
	_word(_duel_narr, "BELIEVE IN VICTORY.", 9, 320, 251 if strive else 245, Color(1, 1, 1, 0.62), 1)

	_duel_num.visible = false
	_duel_ring.visible = false


func _prepare_rock() -> void:
	_rock_built = true
	# Four frames of lightning, from jagged to flat, mirrored in from both screen edges.
	for i in range(4):
		var pair = Node2D.new()
		pair.visible = false
		pair.position = Vector2(320, 170)
		for side in [-1, 1]:
			var bolt = Sprite.new()
			bolt.texture = Art.tex("zap%d" % (i + 1)) if art else Art.pixel_tex("zap%d" % (i + 1))
			bolt.position.x = side * 320
			bolt.modulate = CYAN if side < 0 else MAGENTA
			bolt.offset.x = bolt.texture.get_width() * 0.5
			bolt.scale = Vector2(-side, 1)
			pair.add_child(bolt)
		_rock_zaps.append(pair)
		_rock.add_child(pair)
		_rock.move_child(pair, 0)
	_rock_ring.position = Vector2(320, 160)
	if art:
		_rock_ring.add_child(Art.sprite("gear_rock"))
	else:
		_build_gear(_rock_ring, 84, 97, 115, 10, [[84, 172, 3], [178, 226, 5], [232, 378, 0]])
		_build_shard(_rock_ring, 229, 52, 150, 8)
		_build_shard(_rock_ring, 20, 74, 132, 5)

	_rock_text.position = Vector2(320, 160)
	if art:
		_rock_text.add_child(Art.sprite("rock", Vector2(0, 16)))
		_rock_text.add_child(Art.sprite("lets", Vector2(0, -80)))
	else:
		_word(_rock_text, "ROCK!", 150 if strive else 117, 6, 24, "ffffff", 3, 0.0, 0, true)
		_word(_rock_text, "LET'S", 72 if strive else 54, 0, -66, "ffffff", 3, 0.0, 0, true)


func _process(delta: float) -> void:
	var before = _elapsed
	_elapsed += delta
	if before < DUEL_START and _elapsed >= DUEL_START:
		emit_signal("called", "duel_1")
	if before < ROCK_START and _elapsed >= ROCK_START:
		emit_signal("called", "lets_rock")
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
		_duel_word.position.y = _duel_y() - 8.0 * pow(1.0 - tw, 2)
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
			_duel_ring.rotation = rt * 1.1
			_duel_ring.modulate.a = min(1.0, re * 4.0)

		# Crisp opacity fade-out across ~4 frames at DUEL_END
		_duel.modulate.a = min(1.0, tw * 4.0) * clamp((DUEL_END - _elapsed) / 0.08, 0.0, 1.0)

	elif _rock.visible:
		var rt = _elapsed - ROCK_START
		var dur = ROCK_TIME_BRIEF if brief else ROCK_TIME
		var exit_start = dur - 0.09
		# 1. Initial impact slam (0..0.06s), then steady hold until exit_start
		var slam = min(1.0, rt / 0.06)
		var impact_zoom = 1.0 + 0.24 * pow(1.0 - slam, 2)
		# 2. Cyan/magenta lightning flattens out over ~0.2s, then vanishes before the hold
		var frame = int(rt / 0.05)
		for i in range(_rock_zaps.size()):
			_rock_zaps[i].visible = i == frame
		# 3. Gear ring forms quickly (0.02..0.07s), holds steady, dissolves first on exit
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

	if _elapsed >= ROCK_START + (ROCK_TIME_BRIEF if brief else ROCK_TIME):
		queue_free()
