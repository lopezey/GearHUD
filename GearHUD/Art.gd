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
