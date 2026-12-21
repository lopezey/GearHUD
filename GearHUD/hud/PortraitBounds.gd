extends Reference

var _cache = {}


# Use texture coordinates even when the game's texture cap reduced the image.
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


# One frame of reference for the entire animation, so it never shifts or
# changes scale between frames. Keep the live texture and palette shader.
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
