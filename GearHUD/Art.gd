extends Reference
# Loads the art and fonts in GearHUD/art. The images ship without Godot's import files,
# so they are decoded here, once, and kept for the rest of the session.
# That folder is not in the public repository. Without it the mod keeps the game look.

const PIXEL_FONT = preload("res://ui/PixeloidSans-Bold.ttf")
const FALLBACK_FONT = preload("res://ui/Montserrat-VariableFont_wght.ttf")
const STRIVE_SIZE = {9: 12, 18: 24, 27: 29}  # the size that reads like each pixel size
const WIDE = 13  # Strive's own proportions, for short capitals with room around them
const PIXEL_CUTS = [12, WIDE, 20, 24, 29, 32]  # sizes redrawn on the pixel grid by tools/bake_pixel_font.py
const CACHE = {}  # constant containers are shared by every user of this script

const PINK = Color("f296a5")
const BANNER = Color(1, 1, 1, 0.36)
const RIM = Color("3d2208")  # the thin edge of Strive's gold words


static func available() -> bool:
	if not CACHE.has("available"):
		CACHE["available"] = File.new().file_exists("res://GearHUD/art/strive.otf")
	return CACHE["available"]


static func tex(name: String) -> Texture:
	if not CACHE.has(name):
		var image = Image.new()
		var file = File.new()
		var path = "res://GearHUD/art/%s.webp" % name
		if file.open(path, File.READ) != OK or image.load_webp_from_buffer(file.get_buffer(file.get_len())) != OK:
			push_error("GearHUD: could not load " + path)
		file.close()
		var texture = ImageTexture.new()
		if not image.is_empty():
			# The art is whole pixels at the size it is drawn. Only the combo numbers
			# are drawn at many sizes.
			var flags = Texture.FLAG_FILTER | Texture.FLAG_MIPMAPS if name.begins_with("num") else 0
			texture.create_from_image(image, flags)
		CACHE[name] = texture
	return CACHE[name]


# Strive's own banner behind COUNTER, PUNISH and the other callouts: a faint one behind the lower
# half of the word, rough where the word starts and square `past` its end. `x` and `width` are the
# word's, `foot` its baseline.
static func banner(node: Sprite, name: String, x: float, width: float, past: int, foot: float, flip: bool) -> void:
	node.texture = tex("brush_" + name)
	var size = node.texture.get_size()
	size.x = min(size.x, round(width) + 5 + past)
	node.centered = false
	node.region_enabled = true
	node.region_rect = Rect2(Vector2.ZERO, size)
	node.flip_h = flip
	node.modulate = BANNER
	node.position = Vector2(round(x) - (past if flip else 5), round(foot) + 7 - size.y)


# The Strive look's super level numbers, cut from one strip.
static func level_digit(n: int) -> Texture:
	var key = "level_%d" % n
	if not CACHE.has(key):
		var cut = AtlasTexture.new()
		cut.atlas = tex("level_digits")
		cut.region = Rect2(n * 24, 0, 24, 23)
		CACHE[key] = cut
	return CACHE[key]


# The game look's own paint and lightning, for SLASH!. Drawn once, in two-pixel blocks.
static func pixel_tex(name: String) -> Texture:
	var key = "pixel_" + name
	if not CACHE.has(key):
		var rng = RandomNumberGenerator.new()  # never the match's own
		var image = Image.new()
		if name == "splatter":
			rng.seed = 11
			image.create(200, 200, false, Image.FORMAT_RGBA8)
			image.lock()
			_blot(image, Vector2(100, 100), 21)
			for i in range(22):
				var way = Vector2.RIGHT.rotated(TAU * i / 22.0 + rng.randf_range(-0.12, 0.12))
				_blot(image, Vector2(100, 100) + way * rng.randf_range(17, 23), rng.randf_range(3, 7))
			for i in range(110):
				var far = rng.randf()
				var way = Vector2.RIGHT.rotated(rng.randf() * TAU)
				_blot(image, Vector2(100, 100) + way * (27 + 68 * far * far), rng.randf_range(0.4, 3.2 - 2.0 * far))
		else:
			var frame = int(name.right(3))
			rng.seed = 40 + frame
			var wide = 83 if frame == 1 else 165
			image.create(wide, 41, false, Image.FORMAT_RGBA8)
			image.lock()
			for strand in range(3 if frame < 4 else 2):
				var reach = [15, 13, 8, 4][frame - 1] * (1.0 if strand == 0 else 0.7)
				var from = Vector2(0, 20)
				while from.x < wide - 1:
					var to = Vector2(min(wide - 1, from.x + rng.randi_range(6, 17)), 20 + rng.randf_range(-reach, reach))
					# Thick where it enters the screen, and only in the main strand.
					var thick = 1 if strand > 0 or frame == 4 else int(1 + 4 * (1.0 - to.x / wide))
					for x in range(int(from.x), int(to.x) + 1):
						var y = int(lerp(from.y, to.y, (x - from.x) / max(1.0, to.x - from.x)))
						for row in range(y - thick / 2, y - thick / 2 + thick):
							if row >= 0 and row < 41:
								image.set_pixel(x, row, Color.white)
					from = to
		image.unlock()
		image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
		var texture = ImageTexture.new()
		texture.create_from_image(image, 0)
		CACHE[key] = texture
	return CACHE[key]


static func _blot(image: Image, at: Vector2, radius: float) -> void:
	for y in range(int(max(0, at.y - radius)), int(min(199, at.y + radius)) + 1):
		for x in range(int(max(0, at.x - radius)), int(min(199, at.x + radius)) + 1):
			if Vector2(x, y).distance_to(at) <= radius:
				image.set_pixel(x, y, Color.white)


static func sprite(name: String, at := Vector2.ZERO, tint := Color.white) -> Sprite:
	var s = Sprite.new()
	s.texture = tex(name)
	s.position = at
	s.modulate = tint
	return s


# `strive` picks the Guilty Gear typeface, otherwise the game's own pixel font.
static func font(strive: bool, size: int, outline := 0, outline_color := Color("07080a")) -> DynamicFont:
	strive = strive and available()
	var key = "%s %d %d %s" % [strive, size, outline, outline_color]
	if not CACHE.has(key):
		var f = DynamicFont.new()
		var crisp = strive and size in PIXEL_CUTS
		if crisp:
			f.font_data = load("res://GearHUD/art/strive_%d.ttf" % size)
		else:
			f.font_data = load("res://GearHUD/art/strive.otf") if strive else PIXEL_FONT
		if strive:
			f.font_data.antialiased = false
			f.font_data.hinting = DynamicFontData.HINTING_NONE
		f.size = size
		f.outline_size = outline
		f.outline_color = outline_color
		if strive:
			f.add_fallback(FALLBACK_FONT)  # player names can hold any script
		CACHE[key] = f
	return CACHE[key]


# Smaller text: the Strive font at the size that stands in for `like`, a pixel font.
static func small(strive: bool, like: DynamicFont, outline := -1, wide := false) -> DynamicFont:
	if not strive:
		return like
	return font(true, WIDE if wide else STRIVE_SIZE.get(like.size, like.size), like.outline_size if outline < 0 else outline, Color.black)


# Swaps a label to the other font without moving the middle of its line.
static func restyle(label: Label, strive: bool, outline := -1, wide := false) -> void:
	if not label.has_meta("pixel_font"):
		label.set_meta("pixel_font", label.get_font("font"))
		label.set_meta("pixel_y", label.rect_position.y)
	var like = label.get_meta("pixel_font")
	var font = small(strive, like, outline, wide)
	label.add_font_override("font", font)
	label.rect_position.y = label.get_meta("pixel_y") + round((like.get_height() - font.get_height()) * 0.5)
