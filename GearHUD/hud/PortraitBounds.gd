extends Reference

var _cache = {}
var _faces = {}
var _middles = {}
var _heads = {}
var _shrunk = {}
var _hearts = {}

const BIG = 200.0


func _frame_bounds(tex: Texture) -> Rect2:
	var full = Rect2(Vector2.ZERO, tex.get_size())
	if tex is ViewportTexture or full.get_area() > 2048 * 2048:
		return full
	var im = tex.get_data()
	if im == null or im.empty():
		return full
	if im.is_compressed() and im.decompress() != OK:
		return full
	var used = im.get_used_rect()
	var ratio = full.size / im.get_size()
	return Rect2(used.position * ratio, used.size * ratio)


func face(tex: Texture, width: float) -> Texture:
	var key = [tex, width]
	if _faces.has(key):
		return _faces[key]
	_faces[key] = null
	if tex is AnimatedTexture or tex is ViewportTexture or tex.get_size().x * tex.get_size().y > 2048 * 2048:
		return null
	var im = tex.get_data()
	if im == null or im.empty():
		return null
	if im.is_compressed() and im.decompress() != OK:
		return null
	var used = im.get_used_rect()
	if used.get_area() <= 0:
		return null
	im = im.get_rect(used)
	var found = _find_head(im)
	var big = im.get_width() > max(width, BIG)
	if big:
		im.convert(Image.FORMAT_RGBA8)
		im.resize(int(width), int(max(1, round(im.get_height() * width / im.get_width()))), Image.INTERPOLATE_LANCZOS)
	var out = ImageTexture.new()
	out.create_from_image(im, 0)
	var head = im.get_rect(Rect2(0, 0, im.get_width(), max(1, im.get_height() / 3))).get_used_rect()
	_middles[out] = head.position.x + head.size.x * 0.5
	_heads[out] = found * im.get_width() / used.size.x if found != null else null
	if big:
		_shrunk[out] = true
	if im.get_width() > 90 and im.get_height() > 90:
		_hearts[out] = _find_heart(im)
	_faces[key] = out
	return out


func _find_head(im: Image):
	var wide = im.get_width()
	if wide > 90:
		return null
	var rows = 0
	var top = Vector2.ZERO
	im.lock()
	for y in range(im.get_height()):
		var best = 0
		var end = 0
		var run = 0
		for x in range(wide):
			var c = im.get_pixel(x, y)
			if c.a > 0.9 and c.r > 0.93 and c.g > 0.93 and c.b > 0.93:
				run += 1
				if run > best:
					best = run
					end = x + 1
			else:
				run = 0
		if best >= 5:
			rows += 1
			if rows == 1:
				top = Vector2(0, y)
			if rows == 4:
				im.unlock()
				var over = top.y / (im.get_height() - top.y)
				var is_head = top.y <= 3 or (top.y >= 18 and over < 1.4) or (top.y >= 10 and over < 0.2)
				return Vector2(end - best * 0.5, top.y) if is_head else null
		else:
			rows = 0
	im.unlock()
	return null


func scale(tex: Texture, used: Rect2, width: float, near: float) -> float:
	if used.size.x <= BIG and not _shrunk.has(tex):
		return near
	return min(near, width / max(1.0, used.size.x))


func _find_heart(im: Image) -> Array:
	var plain = im.duplicate()
	plain.convert(Image.FORMAT_RGBA8)
	var data = plain.get_data()
	var wide = plain.get_width()
	var solid = {}
	var sum = Vector2.ZERO
	var count = 0
	for y in range(plain.get_height() - 1):
		for x in range(wide - 1):
			var i = (y * wide + x) * 4
			if data[i + 3] < 230:
				continue
			sum += Vector2(x, y)
			count += 1
			var r = data[i]
			var g = data[i + 1]
			var b = data[i + 2]
			if max(r, max(g, b)) - min(r, min(g, b)) < 90:
				continue
			var under = i + wide * 4
			if data[i + 4] != r or data[i + 5] != g or data[i + 6] != b or data[under] != r or data[under + 1] != g or data[under + 2] != b:
				continue
			var key = r << 16 | g << 8 | b
			if not solid.has(key):
				solid[key] = [0, x, x, y]
			var patch = solid[key]
			patch[0] += 1
			patch[1] = min(patch[1], x)
			patch[2] = max(patch[2], x)
	var most = null
	for patch in solid.values():
		if patch[0] >= 120 and patch[2] - patch[1] < 60 and (most == null or patch[0] > most[0]):
			most = patch
	if most != null:
		return [(most[1] + most[2] + 1) * 0.5, most[3], true]
	var middle = sum / count if count > 0 else im.get_size() * 0.5
	return [middle.x, middle.y - 11.0, false]


func to_heart(tex: Texture, at: Vector2, size: Vector2, view: Rect2, by: float) -> Vector2:
	if not _hearts.has(tex) or size.y <= view.size.y * 3.0:
		return at
	var heart = _hearts[tex]
	var top = view.position.y + (3.0 if heart[2] else view.size.y * 0.5) - heart[1] * by
	return Vector2(view.position.x + view.size.x * 0.5 - heart[0] * by, clamp(top, view.end.y - size.y, view.position.y)).round()


func head(tex: Texture):
	return _heads.get(tex)


func middle(tex: Texture) -> float:
	return _middles.get(tex, tex.get_size().x * 0.5)


func region(tex: Texture) -> Rect2:
	if _cache.has(tex):
		return _cache[tex]
	var bounds = Rect2()
	if tex is AnimatedTexture:
		for i in range(tex.frames):
			var frame = tex.get_frame_texture(i)
			if frame == null:
				continue
			var used = _frame_bounds(frame)
			if used.get_area() > 0:
				bounds = bounds.merge(used) if bounds.get_area() > 0 else used
	else:
		bounds = _frame_bounds(tex)
	if bounds.get_area() == 0:
		bounds = Rect2(Vector2.ZERO, tex.get_size())
	_cache[tex] = bounds
	return bounds
