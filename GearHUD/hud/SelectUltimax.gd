extends "res://GearHUD/hud/SelectAlt.gd"

const COLUMNS = 10
const BLOOD = Color("c8101e")
const DARK_RED = Color("5c0a12")
const CYAN = Color("00c8f0")
const LEAN = 0.2


class Echo extends Node2D:
	var _state = []

	func _init() -> void:
		var shader = Shader.new()
		shader.code = "shader_type canvas_item; void fragment() { COLOR.a *= step(0.5, texture(TEXTURE, UV).a); }"
		material = ShaderMaterial.new()
		material.shader = shader

	func follow(banner: Control, side: int) -> void:
		var shown = banner.texture != null and banner.is_visible_in_tree() and banner.modulate.a * banner.self_modulate.a > 0.25
		visible = shown
		if not shown:
			return
		var state = [banner.texture, get_parent().get_global_transform().affine_inverse() * banner.get_global_transform(), banner.rect_size, banner.flip_h, side]
		if state != _state:
			_state = state
			update()

	func _draw() -> void:
		if _state.empty():
			return
		var size = _state[2]
		var way = -1.0 if _state[4] == 0 else 1.0
		for layer in [[6.0, Color("1238d6")], [3.0, CYAN]]:
			draw_set_transform_matrix(Transform2D(0.0, Vector2(way * layer[0], round(layer[0] / 3.0))) * _state[1])
			draw_texture_rect(_state[0], Rect2(Vector2.ZERO, Vector2(-size.x if _state[3] else size.x, size.y)), false, layer[1])


class Backdrop extends Node2D:
	var _scene = _load()
	var _echoes = [Echo.new(), Echo.new()]

	func _init() -> void:
		for echo in _echoes:
			add_child(echo)

	func _load() -> Texture:
		var image = Image.new()
		var file = File.new()
		if file.open("res://GearHUD/hud/ultimax.png", File.READ) != OK or image.load_png_from_buffer(file.get_buffer(file.get_len())) != OK:
			return null
		file.close()
		var texture = ImageTexture.new()
		texture.create_from_image(image, 0)
		return texture

	func follow(side: int, banner: Control) -> void:
		_echoes[side].follow(banner, side)

	func _shape(points: Array, color: Color) -> void:
		draw_colored_polygon(PoolVector2Array(points), color)

	func _draw() -> void:
		_shape([Vector2(-400, 0), Vector2(1040, 0), Vector2(1040, 360), Vector2(-400, 360)], Color("08080b"))
		_shape([Vector2(-400, 60), Vector2(0, 115), Vector2(0, 190), Vector2(-400, 300)], Color.white)
		_shape([Vector2(640, 20), Vector2(1040, 0), Vector2(1040, 60), Vector2(640, 60)], Color.white)
		_shape([Vector2(640, 170), Vector2(1040, 60), Vector2(1040, 260), Vector2(640, 237)], Color.white)
		if _scene != null:
			draw_texture(_scene, Vector2.ZERO)


func backdrop() -> Node2D:
	return Backdrop.new()


func _near(t: float) -> float:
	return 1.0 + 0.7 * t * t


func _on_strip(t: float, side: float) -> Vector2:
	var x = 320.0 + 324.0 * (0.74 * t + 0.26 * t * t * t)
	var half = 34.0 * _near(t)
	return Vector2(x + side * half * LEAN, 177.0 - (x - 320.0) * LEAN + side * half)


func _edge(side: float, away: float) -> Array:
	var points = []
	for i in range(COLUMNS * 4 + 1):
		var t = float(i) / (COLUMNS * 2) - 1.0
		points.append(_on_strip(t, side) + Vector2(0, away * _near(t)))
	points.push_front(points[0] + (points[0] - points[1]) * 30.0)
	points.push_back(points[-1] + (points[-1] - points[-2]) * 30.0)
	return points


func _band(away: float) -> PoolVector2Array:
	var foot = _edge(1.0, away)
	foot.invert()
	return PoolVector2Array(_edge(-1.0, -away) + foot)


func _build() -> void:
	colors = [[Color("4a4c55"), Color("4a4c55")], [BLOOD, BLOOD], Color("24252b"), DARK_RED]
	centers = [Vector2(56, -84), Vector2(-62, 82)]
	art_size = Vector2(210, 148)
	picks_at = [Rect2(8, 24, 208, 146), Rect2(426, 188, 206, 146)]
	buttons_at = [Vector2(262, 112), Vector2(298, 284)]
	portraits_at = [Vector2(98, 66), Vector2(478, 226)]
	roster_at = Rect2(0, 48, 640, 256)
	wheel_at = Rect2(0, 48, 640, 256)
	_bg_polys = [[_band(4.0), Color.white], [_band(2.5), BLOOD]]
	for row in [-1, 1]:
		for i in range(COLUMNS):
			var t0 = 2.0 * i / COLUMNS - 1.0
			var t1 = 2.0 * (i + 1) / COLUMNS - 1.0
			var far = [_on_strip(t0, row), _on_strip(t1, row)]
			var near = [_on_strip(t0, 0), _on_strip(t1, 0)]
			var pos = (far[0] + far[1] + near[0] + near[1]) * 0.25
			var near_by = _near((t0 + t1) * 0.5)
			var size = Vector2(far[1].x - far[0].x, abs(far[0].y - near[0].y))
			slots.append({
				"pos": pos,
				"outer": _cell(far, near, near_by),
				"lit": _cell(far, near, near_by),
				"inner": _cell(far, near, near_by + 1.0),
				"foot": size.y * 0.5 - 13.0,
				"text": 4,
				"by": near_by,
				"tag": pos + Vector2(-size.x * 0.5 + 10, -size.y * 0.5 + 9),
				"hit": Vector2(floor(size.x) - 8, floor(size.y) - 4),
			})


func _cell(far: Array, near: Array, gap: float) -> PoolVector2Array:
	var mid = (far[0] + far[1] + near[0] + near[1]) * 0.25
	var points = [far[0], far[1]]
	points.append(near[1].linear_interpolate(far[1], 0.2))
	points.append(near[1].linear_interpolate(near[0], 0.14))
	points.append(near[0].linear_interpolate(near[1], 0.14))
	points.append(near[0].linear_interpolate(far[0], 0.2))
	var out = PoolVector2Array()
	for p in points:
		out.append(Vector2(p.x - sign(p.x - mid.x) * gap, p.y - sign(p.y - mid.y) * gap))
	return out


func place_roster(skin, entries: Array) -> void:
	.place_roster(skin, entries)
	var box = skin.css.bttContainer
	while box is Control:
		skin._apply_value(box, "mouse_filter", Control.MOUSE_FILTER_IGNORE)
		if box == skin.css.scroll_container:
			break
		box = box.get_parent()


func _slot_of(j: int, total: int) -> int:
	var across = int(ceil(total / 2.0))
	return (j / across) * COLUMNS + int((COLUMNS - across) / 2) + j % across


func _draw_header(skin) -> void:
	var pad = max(0.0, skin.position.x)
	skin._bar(-pad, 0, 640 + pad * 2, 21, 0, INK)
	skin._bar(-pad, 20, 640 + pad * 2, 2, 0, CYAN)
	skin._text("VERSUS MODE", 96, 10, 140, Color.white)
	skin._text("SELECT YOUR FIGHTER", 540, 10, 150, Color.white)


func _draw_center(_skin) -> void:
	pass


func _draw_sides(skin, showns: Array, wms: Array) -> void:
	for i in [0, 1]:
		var col = P1_COL if i == 0 else P2_COL
		var at = Vector2(312, 88) if i == 0 else Vector2(348, 258)
		skin._text_at("PLAYER " + str(i + 1), at, -LEAN, -50, -24, 60, col)
		if wms[i] != null and wms[i][0] != null:
			skin._banner_wordmark(wms[i][0], at.x, at.y)
		else:
			_draw_name(skin, showns[i].to_upper(), at, col)
		skin._edge_label("SELECT CHARACTER", 31 if i == 0 else 611, 74 if i == 0 else 284, -1.33, Color.white)
		if skin.hint(i):
			var hx = 14 if i == 0 else 514
			var hy = 30 if i == 0 else 314
			var d = 1 if i == 0 else -1
			skin._bar(hx, hy, 112, 16, 6 * d, col)
			skin._bar(hx + 2, hy + 2, 108, 14, 5 * d, INK)
			skin._text("CLICK TO CHANGE", hx + 56 + 3 * d, hy + 9, 104, Color.white, false, true)


func _draw_name(skin, text: String, at: Vector2, col: Color) -> void:
	if text == "":
		return
	var wide = _xl_font.get_string_size(text).x
	var font = _xl_font
	if wide * 0.7 > 180.0:
		font = skin._banner_large
		wide = font.get_string_size(text).x
	var squeeze = min(1.0, 180.0 / max(1.0, wide))
	var first = font.get_string_size(text.left(1)).x
	var base = Vector2(-wide * squeeze * 0.5, font.get_ascent() - font.get_height() * 0.5)
	for layer in [[3, INK, INK], [0, col, Color.white]]:
		var shift = Vector2(layer[0], layer[0])
		skin.draw_set_transform_matrix(Transform2D(-LEAN, at) * Transform2D(Vector2(squeeze, 0), Vector2(0, 1), base + shift))
		skin.draw_string(font, Vector2.ZERO, text.left(1), layer[1])
		skin.draw_string(font, Vector2(first, 0), text.substr(1), layer[2])
	skin.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
