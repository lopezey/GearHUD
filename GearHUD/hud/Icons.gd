extends Node2D
# Coordinates are local to Side. Its negative scale mirrors P2, except for text.
const AIR = preload("res://ui/HUD/air_movement.png")
const CANCEL = preload("res://ui/HUD/feint.png")
const Art = preload("res://GearHUD/Art.gd")
const SPENT = Color(0.28, 0.32, 0.36)
const AIR_X = 101
const CANCEL_X = 163
const STEP = 13
const MAX_ICONS = 4

var mirrored = false
var font: Font
var _pixel_font: Font
var _captions = []
var _now = []


func setup(flip: bool, label_font: Font) -> void:
	mirrored = flip
	font = label_font
	_pixel_font = label_font
	_caption("Air Options", AIR_X)
	_caption("Free Cancels", CANCEL_X)


func _caption(title: String, center: int) -> void:
	var label = Label.new()
	label.text = title
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_font_override("font", font)
	label.add_color_override("font_color", Color("f4f1e8"))
	label.add_color_override("font_color_shadow", Color.black)
	label.add_constant_override("shadow_offset_x", 1)
	label.add_constant_override("shadow_offset_y", 1)
	add_child(label)
	_captions.append([label, center])
	_place(label, center)


func set_strive(on: bool) -> void:
	font = Art.small(on, _pixel_font)
	for caption in _captions:
		caption[0].add_font_override("font", font)
		_place(caption[0], caption[1])
	update()


func _place(label: Label, center: int) -> void:
	label.rect_size = Vector2.ZERO
	var size = label.get_minimum_size()
	var direction = -1 if mirrored else 1
	if font != _pixel_font:  # the wider Strive captions need a gap between them
		center += -1 if center == AIR_X else 1
	label.rect_scale.x = direction
	label.rect_position = Vector2(center - direction * floor(size.x / 2), 31 + round((_pixel_font.get_height() - size.y) * 0.5))


# A negative air_bar means separate charges instead of a fuel gauge.
func show_counts(cancels: int, cancels_max: int, air: int, air_max: int, air_bar: float) -> void:
	var now = [cancels, cancels_max, air, air_max, air_bar]
	if now != _now:
		_now = now
		update()


func _draw() -> void:
	if _now.empty():
		return
	_charges(CANCEL, _now[0], _now[1], CANCEL_X)
	if _now[4] < 0.0:
		_charges(AIR, _now[2], _now[3], AIR_X)
	else:
		var fill = round(36 * clamp(_now[4], 0.0, 1.0))
		draw_rect(Rect2(AIR_X - 20, 46, 40, 8), Color("186397"))
		draw_rect(Rect2(AIR_X - 19, 47, 38, 6), Color("0b0c10"))
		if fill > 0:
			draw_rect(Rect2(AIR_X + 18 - fill, 48, fill, 4), Color("f4f1e8"))


func _charges(icon: Texture, left: int, slots: int, center: int) -> void:
	slots = int(max(left, slots))
	if slots <= 0:
		return
	if slots > MAX_ICONS:
		var text = "x%d" % left
		var width = font.get_string_size(text).x
		var start = -floor((icon.get_width() + 2 + width) / 2)
		draw_set_transform(Vector2(center, 50), 0, Vector2(-1 if mirrored else 1, 1))
		draw_texture(icon, Vector2(start, -floor(icon.get_height() / 2)), Color.white if left > 0 else SPENT)
		draw_string(font, Vector2(start + icon.get_width() + 2, 4), text)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		return
	# Omit the tapered ends when the icons need the entire width.
	if slots < 4:
		_wings(center, int(ceil(slots * STEP / 2.0)) + 1)
	var start_x = center - floor(STEP * (slots - 1) / 2.0)
	for i in range(slots):
		var pos = Vector2(start_x + STEP * i, 50) - (icon.get_size() / 2).ceil()
		draw_texture(icon, pos, Color.white if i < left else SPENT)


func _wings(center: int, gap: int) -> void:
	var air = center == AIR_X
	var end_x = 25 if air else 31
	for direction in [-1, 1]:
		draw_set_transform(Vector2(center, 44), 0, Vector2(direction, 1))
		if end_x - gap >= 8:
			draw_colored_polygon(PoolVector2Array([
				Vector2(gap, 0), Vector2(end_x, 0), Vector2(end_x - 6, 5),
				Vector2(end_x - 3, 5), Vector2(gap + 2, 7)
			]), Color("263341") if air else Color("3d321f"))
		draw_colored_polygon(PoolVector2Array([
			Vector2(gap, 0), Vector2(end_x, 0), Vector2(gap + 1, 2)
		]), Color("64dcff") if air else Color("ffd415"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
