extends Node2D
# A visual-only intro on the stage. No input capture or match timers.
var _vs = Node2D.new()
var _vs_top = Node2D.new()
var _vs_bot = Node2D.new()
var _vs_mid = Node2D.new()
var _vs_gear = Node2D.new()
var _duel = Node2D.new()
var _rock = Node2D.new()
var _elapsed = 0.0
var _p1_name = "P1"
var _p2_name = "P2"

const FONT_DATA = preload("res://ui/PixeloidSans-Bold.ttf")
const CUT_SHADER = preload("res://GearHUD/cut.gdshader")
const BONE = "f4f1e8"
const INK = "0b0c10"
const GOLD = "ffd415"
const RED = "c4182a"
const P1_COLOR = "aca2ff"
const P2_COLOR = "ff7a81"
const VS_END = 1.35
const DUEL_END = 2.15
const ROCK_END = 3.05


func setup(p1: String, p2: String) -> void:
	_p1_name = p1.to_upper() if p1.strip_edges() != "" else "P1"
	_p2_name = p2.to_upper() if p2.strip_edges() != "" else "P2"


func _strip(root, x, y, w, h, k, color):
	var n = Polygon2D.new()
	n.polygon = PoolVector2Array([Vector2(x + k, y), Vector2(x + w, y), Vector2(x + w - k, y + h), Vector2(x, y + h)])
	n.color = Color(color)
	root.add_child(n)


func _rect(root, x, y, w, h, color):
	var n = Polygon2D.new()
	n.polygon = PoolVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	n.color = color
	root.add_child(n)


func _word(root, caption, size, x, y, color, outline = 1, max_w = 0.0, align_mode = 0):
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


func _build_gear() -> void:
	_vs_gear.position = Vector2(320, 136)
	var outer = Polygon2D.new()
	outer.polygon = _gear_poly(6, 44.0, 33.0)
	outer.color = Color("0b0c10")
	_vs_gear.add_child(outer)
	var body = Polygon2D.new()
	body.polygon = _gear_poly(6, 42.0, 31.0)
	body.color = Color("262933")
	_vs_gear.add_child(body)
	var hole = Polygon2D.new()
	hole.polygon = _ring_poly(21.0, 0.0, 0.0, TAU, 24)
	hole.color = Color(0.05, 0.06, 0.08, 0.72)
	_vs_gear.add_child(hole)
	var arc1 = Polygon2D.new()
	arc1.polygon = _ring_poly(27.0, 22.0, 0.25, 2.35, 18)
	arc1.color = Color("d93b6b")
	_vs_gear.add_child(arc1)
	var arc2 = Polygon2D.new()
	arc2.polygon = _ring_poly(27.0, 22.0, 3.40, 5.20, 16)
	arc2.color = Color("5a6070")
	_vs_gear.add_child(arc2)


func _ready() -> void:
	name = "GearRoundStart"
	z_index = 20
	add_child(_vs)
	_vs.add_child(_vs_mid)
	_vs_mid.add_child(_vs_gear)
	_vs.add_child(_vs_top)
	_vs.add_child(_vs_bot)
	add_child(_duel)
	add_child(_rock)
	# Strive-style Versus screen: top-left P1 name + crimson shadow, rotating center gear + "Versus", bottom-right P2 name + blue shadow.
	_build_gear()
	_word(_vs_mid, "Versus", 27, 320, 136, "ffffff", 2)
	# Top-left P1
	_word(_vs_top, _p1_name, 36, 30, 60, P1_COLOR, 0, 320.0, -1)
	_word(_vs_top, _p1_name, 36, 28, 58, "ffffff", 0, 320.0, -1)
	_rect(_vs_top, -640, 99, 1920, 1, Color(1, 1, 1, 0.85))
	_word(_vs_top, "PLAYER 1", 9, 28, 103, P1_COLOR, 1, 0.0, -1)
	_rect(_vs_top, 84, 104, 1, 10, Color(1, 1, 1, 0.9))
	_word(_vs_top, "HEAVEN OR HELL  //  DUEL 1", 9, 91, 103, Color(1, 1, 1, 0.65), 1, 0.0, -1)
	# Bottom-right P2 (kept clear of the DI wheels and stage floor)
	_word(_vs_bot, _p2_name, 36, 614, 130, P2_COLOR, 0, 320.0, 1)
	_word(_vs_bot, _p2_name, 36, 612, 128, "ffffff", 0, 320.0, 1)
	_rect(_vs_bot, -640, 169, 1920, 1, Color(1, 1, 1, 0.85))
	_word(_vs_bot, "PLAYER 2", 9, 612, 173, P2_COLOR, 1, 0.0, 1)
	_rect(_vs_bot, 555, 174, 1, 10, Color(1, 1, 1, 0.9))
	_word(_vs_bot, "YOUR INPUT BREATHES LIFE INTO THE FIGHT", 9, 548, 173, Color(1, 1, 1, 0.65), 1, 0.0, 1)
	# DUEL 1
	_strip(_duel, 137, 126, 365, 5, 12, RED)
	_strip(_duel, 168, 134, 303, 2, 6, GOLD)
	_strip(_duel, 199, 98, 242, 65, 22, INK)
	_strip(_duel, 352, 84, 80, 91, 30, RED)
	_strip(_duel, 430, 84, 9, 91, 30, GOLD)
	_word(_duel, "DUEL", 54, 261, 129, BONE, 2)
	_word(_duel, "1", 90, 387, 128, BONE, 3)
	# LET'S ROCK!
	_strip(_rock, 49, 155, 544, 7, 30, RED)
	_strip(_rock, 97, 165, 435, 3, 15, GOLD)
	for sign_ in [-1, 1]:
		var l = _word(_rock, "LET'S ROCK!", 81, 320 + sign_ * 3, 128, BONE, 3)
		var mat = ShaderMaterial.new()
		mat.shader = CUT_SHADER
		mat.set_shader_param("side", float(sign_))
		mat.set_shader_param("slope", 0.10)
		mat.set_shader_param("gap", 3.0)
		mat.set_shader_param("start", l.rect_size.y * 0.5 + l.rect_size.x * 0.05)
		l.material = mat
	_duel.visible = false
	_rock.visible = false
	_process(0.0)


func _process(delta: float) -> void:
	_elapsed += delta
	_vs.visible = _elapsed < VS_END
	_duel.visible = _elapsed >= VS_END and _elapsed < DUEL_END
	_rock.visible = _elapsed >= DUEL_END
	if _vs.visible:
		var t = min(1.0, _elapsed / 0.14)
		var slide = round(140.0 * pow(1.0 - t, 3))
		_vs_top.position.x = -slide
		_vs_bot.position.x = slide
		var zoom = 1.0 + 0.28 * pow(1.0 - t, 2)
		_vs_mid.scale = Vector2.ONE * zoom
		_vs_mid.position = Vector2(320, 136) * (1.0 - zoom)
		_vs_gear.rotation = _elapsed * 0.75
		_vs.modulate.a = clamp((VS_END - _elapsed) / 0.09, 0.0, 1.0) * min(1.0, t * 4.0)
	elif _duel.visible:
		var dt = _elapsed - VS_END
		var t = min(1.0, dt / 0.12)
		_duel.position.x = -round(170 * pow(1.0 - t, 3))
		_duel.modulate.a = min(1.0, t * 3.0)
	else:
		var rt = _elapsed - DUEL_END
		var t = min(1.0, rt / 0.10)
		var zoom = 1.0 + 0.32 * pow(1.0 - t, 2)
		_rock.scale = Vector2.ONE * zoom
		_rock.position = Vector2(320, 128) * (1.0 - zoom)
		_rock.modulate.a = clamp((ROCK_END - _elapsed) / 0.15, 0.0, 1.0)
	if _elapsed >= ROCK_END:
		queue_free()
