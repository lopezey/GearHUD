extends Node2D
# Non-interactive decoration. Redraw only when the underlying control changes.
enum { HEADER, TURN, MARK, DIAL, PAD }
const ROMAN = 1
const GOLD = Color("ffd257")
const STEEL = Color("414e5a")
const CYAN = Color("65e6ff")
const INK = Color("090b0e")
const WHITE = Color("f4f1e8")
const COLORS = {"Attack": Color("ffd415"), "Movement": Color("d0e3e8"), "Defense": Color("e06bcc"), "Special": Color("ff4458"), "Super": Color("43afff")}
var _dial_label
var _dial_alpha
var generation = 0
var _original
var _alpha = 1.0
var _kind
var _font
var _plain
var _state = []


func setup(original, kind, font, plain) -> void:
	_kind = kind
	_font = font
	_plain = plain
	_original = original
	if kind == DIAL:
		modulate.a = 0.92
	elif kind == PAD:
		modulate.a = 0.92
	elif kind == HEADER or kind == TURN:
		modulate.a = 0.94
	if original != null:
		# Preserve inherited modulation, including last-move indicators and Hold.
		_alpha = original.self_modulate.a
		original.self_modulate.a = 0.0


func restore() -> void:
	if is_instance_valid(_dial_label):
		_dial_label.self_modulate.a = _dial_alpha
	if is_instance_valid(_original):
		_original.self_modulate.a = _alpha


func _change(state: Array) -> void:
	if state != _state:
		_state = state
		update()


func show_header(style, category, active, label) -> void:
	var sz = get_parent().rect_size
	var txt = label.text
	var tw = _font.get_string_size(txt).x
	var pw = sz.x
	var ox = 0.0
	if tw > sz.x - 6.0:
		pw = min(160.0, tw + 10.0)
		ox = round((sz.x - pw) * 0.5)
	if position.x != ox:
		position.x = ox
	var want_z = 3 if pw > sz.x else 0
	if z_index != want_z:
		z_index = want_z
	_change([style, Vector2(pw, sz.y), category, active, txt, label.modulate])


func show_turn(style, btn, hold, chosen) -> void:
	if hold and position != btn.rect_position:
		position = btn.rect_position
	_change([style, btn.rect_size, btn.text.strip_edges(), btn is CheckButton, btn.pressed if not hold else chosen,
		btn.disabled, btn.name == "SelectButton", btn.is_hovered() or btn.has_focus(), hold, btn.icon])


func show_mark(style) -> void:
	_change([style, get_parent().rect_size])


func _draw() -> void:
	if _state.empty():
		return
	var size = _state[1]
	match _kind:
		HEADER: _header(size.x, size.y)
		TURN: _turn(size.x, size.y)
		MARK: _mark(size)
		DIAL: _dial()
		PAD: _pad(size.x,size.y)


func _bar(x, y, w, h, color, lean = 0) -> void:
	draw_colored_polygon(PoolVector2Array([Vector2(x+lean,y), Vector2(x+w,y),
		Vector2(x+w-lean,y+h), Vector2(x,y+h)]), color)


func _gem(x, y, r, color) -> void:
	draw_colored_polygon(PoolVector2Array([Vector2(x-r,y), Vector2(x,y-r),
		Vector2(x+r,y), Vector2(x,y+r)]), color)


func _text(value, center, h, tone, limit = 0.0) -> void:
	var font = _plain if tone == INK else _font
	var w = font.get_string_size(value).x
	var scale_x = min(1.0, limit / max(1.0, w)) if limit > 0.0 else 1.0
	var x = round(center - w * scale_x * 0.5)
	var y = floor((h - font.get_height()) / 2) + font.get_ascent()
	if scale_x < 1.0:
		draw_set_transform(Vector2(x, y), 0, Vector2(scale_x, 1.0))
		draw_string(font, Vector2.ZERO, value, tone)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		draw_string(font, Vector2(x, y), value, tone)


func _metal(w, h, active) -> void:
	var edge = Color("98642e") if active else STEEL
	draw_colored_polygon(PoolVector2Array([Vector2(0,0), Vector2(w,0), Vector2(w-3,4),
		Vector2(w,h), Vector2(0,h), Vector2(3,4)]), edge)
	draw_colored_polygon(PoolVector2Array([Vector2(3,1), Vector2(w-3,1), Vector2(w-5,5),
		Vector2(w-2,h-1), Vector2(2,h-1), Vector2(5,5)]), Color(0.286, 0.153, 0.106, 0.82) if active else Color(0.02, 0.03, 0.04, 0.76))
	for sign_ in [1,-1]:
		draw_set_transform(Vector2(0 if sign_ == 1 else w, 0), 0, Vector2(sign_,1))
		draw_colored_polygon(PoolVector2Array([Vector2(0,-2),Vector2(9,1),Vector2(4,2),Vector2(6,6)]),edge)
		draw_colored_polygon(PoolVector2Array([Vector2(0,h+2),Vector2(7,h-4),Vector2(5,h-1),Vector2(10,h)]),edge)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func _header(w, h) -> void:
	var active = _state[3]
	var original = _state[5]
	var tone = Color("c2c8cc")
	if _state[0] == ROMAN:
		if active:
			_bar(0,0,w,11,Color("13343d"),3)
			draw_colored_polygon(PoolVector2Array([Vector2(w/2-4,12),Vector2(w/2+4,12),Vector2(w/2,15)]),CYAN)
		_bar(1,11,w-2,1,Color("25313b"))
		var length = w-2 if active else 18
		_bar((w-length)/2,10,length,2,CYAN if active else COLORS.get(_state[2], GOLD),2)
		tone = CYAN if active else Color("969da4")
	else:
		var mh = max(12.0, h)
		_metal(w,mh,active)
		_gem(w/2,mh,3,GOLD if active else STEEL)
		_gem(w/2,mh,1,INK)
		if active:
			tone = GOLD
	# Retain the game's hover, prediction and move-name feedback.
	if original == Color.green:
		tone = Color("60e69b")
	elif original == Color.white and not active:
		tone = WHITE
	var txt = _state[4]
	var max_w = max(12.0, w - 6.0)
	if _font.get_string_size(txt).x > max_w:
		while txt.length() > 3 and _font.get_string_size(txt + "..").x > max_w:
			txt = txt.substr(0, txt.length() - 1)
		txt += ".."
	_text(txt, w/2, max(12.0, h), tone)


func _turn(w, h) -> void:
	var toggle = _state[3]
	var dim = _state[5]
	var checked = _state[4] and not dim
	var lock = _state[6]
	var hot = (checked or lock) and not dim
	var hover = _state[7] and not dim
	var tone = WHITE
	if _state[0] == ROMAN:
		if lock and hot:
			_bar(0,0,w,h-1,WHITE if hover else CYAN,4)
			tone = INK
		else:
			_bar(2,h-1,w-4,1,CYAN if hover else Color("293941"))
			if checked or _state[8]:
				tone = CYAN
		if toggle:
			_bar(w-15,4,12,4,Color("304049"))
			_bar(w-8 if checked else w-15,2,5,8,CYAN if checked else Color("7a848b"))
	else:
		_metal(w,h-1,hot)
		tone = GOLD if hot else Color("d2d6d8")
		if hover:
			_bar(5,h-2,w-10,1,GOLD)
			tone = WHITE
		if toggle:
			_gem(w-10,floor(h/2),5,GOLD if checked else STEEL)
			_gem(w-10,floor(h/2),3,Color("cf6525") if checked else INK)
			if checked:
				_gem(w-10,floor(h/2),2,WHITE)
	var center = floor(w/2) - (5 if toggle else 0)
	if _state[9] != null:
		var side = min(16, h-2)
		draw_texture_rect(_state[9],Rect2(3,floor((h-side)/2),side,side),false,Color(1,1,1,0.5 if dim else 1.0))
		center += floor(side/2)
	_text(_state[2],center,h,Color("656d77") if dim else tone)


func _mark(size) -> void:
	var roman = _state[0] == ROMAN
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.03,0.85,1,0.14) if roman else Color(1,0.52,0.05,0.16))
	for i in range(4):
		draw_set_transform(size/2,i*PI/2,Vector2.ONE)
		var r = -size.x/2
		if roman:
			_bar(r,r,6,2,CYAN)
			_bar(r,r,2,6,CYAN)
		else:
			draw_colored_polygon(PoolVector2Array([Vector2(r,r),Vector2(r+7,r),Vector2(r+2,r+2),Vector2(r,r+7)]),GOLD)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func show_pad(style,panel) -> void:
	_change([style,panel.rect_size])


func _pad(w,h) -> void:
	var edge = Color("226078") if _state[0] == ROMAN else Color("39434d")
	var tip = CYAN if _state[0] == ROMAN else GOLD
	draw_colored_polygon(PoolVector2Array([Vector2(0,0),Vector2(w,0),Vector2(w,h-5),
		Vector2(w-5,h),Vector2(5,h),Vector2(0,h-5)]),edge)
	draw_colored_polygon(PoolVector2Array([Vector2(1,1),Vector2(w-1,1),Vector2(w-1,h-6),
		Vector2(w-6,h-1),Vector2(6,h-1),Vector2(1,h-6)]),Color(0.02, 0.02, 0.03, 0.72))
	for d in [-1,1]:
		draw_set_transform(Vector2(w if d < 0 else 0,0),0,Vector2(d,1))
		draw_colored_polygon(PoolVector2Array([Vector2(0,0),Vector2(13,0),Vector2(5,4),
			Vector2(8,4),Vector2(0,min(13,h/2))]),edge)
		draw_colored_polygon(PoolVector2Array([Vector2(0,h-8),Vector2(8,h),Vector2(4,h),Vector2(0,h-4)]),tip)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


# Draw beneath the native nub. The game still draws the current direction,
# last DI, and both numeric readouts, and handles all pointer input.
func show_dial(di, keep_panel = false, style = 0) -> void:
	if _dial_label == null:
		_dial_label = di.get_node_or_null("Label")
		if _dial_label == null:
			return
		_dial_alpha = _dial_label.self_modulate.a
		_dial_label.self_modulate.a = 0.0
	var panel = di.get_node_or_null("PlotPanel")
	var mid = di.midpoint() if di.has_method("midpoint") else (panel.rect_size * 0.5 if panel != null else Vector2(25, 25))
	var base = Vector2.ZERO if get_parent() == di else di.rect_position
	var ppos = panel.rect_position if panel != null else Vector2.ZERO
	var psz = panel.rect_size if panel != null else Vector2(50, 50)
	var centered_x = panel != null and abs(mid.x - psz.x * 0.5) < 4.0
	var full_circle = not keep_panel or (centered_x and abs(psz.x - psz.y) < 4.0 and abs(mid.y - psz.y * 0.5) < 4.0)
	var semi = keep_panel and not full_circle and centered_x and mid.y > psz.y * 0.75
	var mode = 0 if full_circle else (1 if semi else 2)
	var center = base + ppos + (mid if mode < 2 else Vector2(psz.x * 0.5, psz.y * 0.5))
	if position != center:
		position = center
	var fl = panel.get("flash") if panel != null else false
	_change([style, psz, _dial_label.text, bool(fl), keep_panel, mode])


func _arc_seg(r0: float, r1: float, a0: float, a1: float, steps: int = 5) -> PoolVector2Array:
	var pts = PoolVector2Array()
	for i in range(steps + 1):
		var a = lerp(a0, a1, float(i) / float(steps))
		pts.append(Vector2(cos(a) * r1, sin(a) * r1))
	for i in range(steps, -1, -1):
		var a = lerp(a0, a1, float(i) / float(steps))
		pts.append(Vector2(cos(a) * r0, sin(a) * r0))
	return pts


func _dial() -> void:
	var roman = _state[0] == ROMAN
	var steel = Color("226078") if roman else Color("39434d")
	var keep_panel = _state.size() > 4 and _state[4]
	var mode = _state[5] if _state.size() > 5 else 0
	var r = min(_state[1].x * 0.5, _state[1].y) if mode == 1 else (max(23.0, min(_state[1].x, _state[1].y) * 0.5) if keep_panel else 23.0)
	if mode == 1:
		# Upper semicircle (e.g. JumpArc): outer Gear spikes or Roman Cancel halo + rim + flat base rail
		if roman:
			for i in range(4):
				var a0 = -PI + PI * float(i) / 4.0 + 0.08
				var a1 = -PI + PI * float(i + 1) / 4.0 - 0.08
				draw_colored_polygon(_arc_seg(r + 2.8, r + 4.8, a0, a1, 5), CYAN if i % 2 == 0 else steel)
			for i in [0, 1, 2]:
				var a = -PI * 0.75 + PI * 0.25 * float(i)
				draw_line(Vector2(cos(a) * (r + 1.0), sin(a) * (r + 1.0)), Vector2(cos(a) * (r + 6.8), sin(a) * (r + 6.8)), CYAN, 1.0)
		else:
			var sc = r / 23.0
			for d in [-1, 1]:
				draw_set_transform(Vector2.ZERO, 0, Vector2(d * 0.85 * sc, sc))
				draw_colored_polygon(PoolVector2Array([Vector2(14,-20),Vector2(30,-23),Vector2(25,-16),
					Vector2(29,-16),Vector2(22,-7)]), steel)
				draw_colored_polygon(PoolVector2Array([Vector2(22,-16),Vector2(27,-19),Vector2(22,-12)]), Color("73818a"))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		draw_colored_polygon(_arc_seg(r - 1.0, r + 3.0, -PI, 0.0, 28), steel)
		draw_colored_polygon(_arc_seg(r - 1.0, r + 1.0, -PI, 0.0, 28), INK)
		draw_colored_polygon(_arc_seg(r - 1.0, r, -PI, 0.0, 28), CYAN if roman else Color("c4182a"))
		draw_rect(Rect2(-r - 3.0, -1.0, (r + 3.0) * 2.0, 3.0), steel)
	elif mode == 0:
		if roman:
			# Roman Cancel magic halo: segmented concentric cyan ring + diagonal ticks
			var outer_r0 = r + (3.2 if keep_panel else 4.2)
			var outer_r1 = r + (4.8 if keep_panel else 6.4)
			for i in range(8):
				var a0 = TAU * float(i) / 8.0 + 0.10
				var a1 = TAU * float(i + 1) / 8.0 - 0.10
				draw_colored_polygon(_arc_seg(outer_r0, outer_r1, a0, a1, 4), CYAN if i % 2 == 0 else steel)
			for i in range(4):
				var a = PI * 0.25 + PI * 0.5 * float(i)
				draw_line(Vector2(cos(a) * (r + 1.5), sin(a) * (r + 1.5)), Vector2(cos(a) * (outer_r1 + 2.5), sin(a) * (outer_r1 + 2.5)), CYAN, 1.0)
		else:
			var sx = 0.82 if keep_panel else 1.0
			var sy = r / 23.0
			for d in [-1,1]:
				draw_set_transform(Vector2.ZERO,0,Vector2(d * sx * sy, sy))
				draw_colored_polygon(PoolVector2Array([Vector2(14,-20),Vector2(33,-25),Vector2(26,-17),
					Vector2(32,-18),Vector2(22,-7)]),steel)
				draw_colored_polygon(PoolVector2Array([Vector2(21,8),Vector2(32,18),Vector2(26,17),
					Vector2(30,24),Vector2(12,20)]),steel)
				draw_colored_polygon(PoolVector2Array([Vector2(23,-17),Vector2(29,-21),Vector2(23,-13)]),Color("73818a"))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		# Translucent interior matching vanilla DI/Aim opacity, with crisp outer Gear/Roman ring
		draw_colored_polygon(_arc_seg(r - 1.0, r + 3.0, 0.0, TAU, 36), steel)
		draw_colored_polygon(_arc_seg(r - 1.0, r + 1.0, 0.0, TAU, 36), INK)
		draw_colored_polygon(_arc_seg(r - 1.0, r, 0.0, TAU, 36), CYAN if roman else (Color("c4182a") if keep_panel else Color("266782")))
		if not keep_panel:
			var bg_c = Color(0.06, 0.16, 0.20, 0.76) if (roman and _state[3]) else (Color(0.01, 0.03, 0.04, 0.72) if roman else (Color(0.08, 0.12, 0.15, 0.76) if _state[3] else Color(0.01, 0.015, 0.02, 0.72)))
			draw_circle(Vector2.ZERO, r - 1.0, bg_c)
			for i in range(8):
				draw_set_transform(Vector2.ZERO,TAU*i/8,Vector2.ONE)
				draw_line(Vector2(4,0),Vector2(19,0),Color(0.12, 0.33, 0.40, 0.70) if roman else Color(0.19, 0.26, 0.32, 0.70))
				draw_colored_polygon(PoolVector2Array([Vector2(22,-2),Vector2(22,2),Vector2(18,0)]),CYAN if (roman or i%2==0) else Color("8197a5"))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			draw_circle(Vector2.ZERO,5,INK)
			draw_circle(Vector2.ZERO,3,CYAN)
			draw_circle(Vector2.ZERO,2,INK)
	var ny = round(-_state[1].y * 0.5 - 13.0) if mode == 2 else (round(-r - 14.0) if (keep_panel or mode == 1) else -33)
	var w = floor(_font.get_string_size(_state[2]).x/2)+6
	_bar(-w-2,ny,2*w+5,11,steel,5)
	_bar(-w,ny+1,2*w+1,10,Color(0.075, 0.204, 0.239, 0.80) if roman else Color(0.035, 0.043, 0.055, 0.80),4)
	_bar(-w-1,ny+10,2*w-2,2,CYAN if roman else Color("ffd415"),2)
	draw_set_transform(Vector2(0,ny),0,Vector2.ONE)
	_text(_state[2],0,11,CYAN if roman else WHITE)
