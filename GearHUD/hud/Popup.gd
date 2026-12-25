extends Node2D
# Every callout lands in the same spot: near its player's edge, between the health bar
# and the combo number, which leaves room for it. Holds are in real seconds.
const KINDS = {
	"super": ["SUPER!", 1.4, Color("d8388a"), Color("ff8fd0")],
	"burst": ["BURST!", 1.2, Color("d99b00"), Color("1d8df5")],
	"parry": ["PARRY!", 1.2, Color("1d8df5"), Color("9fe0ff")],
	"punish": ["PUNISH!", 1.1, Color("c2481c"), Color("ffa65c")],
	"reversal": ["REVERSAL!", 1.1, Color("6a3fc4"), Color("c3a6ff")],
	"cancel": ["FREE CANCEL", 1.0, Color("6f8c17"), Color("cfe650")],
	"whiff": ["WHIFF", 1.0, Color("39434d"), Color("6b7a86")]
}
const MAX_WIDTH = 144.0
const TOP = 59.0
const GOLD = Color("f7a838")
export(Font) var small_font = null
export(Font) var tag_font = null
export var flip = false
const Art = preload("res://GearHUD/Art.gd")
var strive = true
var art = false
var _logo: Sprite = null
var _brush: Sprite = null
var _initial: Label = null
var faded_at = null  # where REVERSAL goes in the Strive look. ComboStage draws it, behind the fighters
var _kind = ""
var _tween: SceneTreeTween


func _ready() -> void:
	visible = false
	z_index = 10  # over big combo numbers, and the extras some fighters keep up there


func show_kind(kind: String, below := 0.0, text_override: String = "", tag: String = "", style := 0) -> void:
	if visible and kind in ["whiff", "cancel", "punish", "reversal"] and _kind in ["super", "burst", "parry"]:
		return
	clear()
	_kind = kind
	var info = KINDS[kind]
	var compact = style == 1
	var title = info[0] if text_override.empty() else text_override
	var big = not compact and kind in ["super", "burst", "parry", "punish", "reversal"]
	var font = small_font if big and small_font.get_string_size(title).x <= MAX_WIDTH else tag_font
	var ink = Color("ffd657") if not compact else Color("f4f1e8")
	# `below` is the foot of a side COUNTER that is still up.
	var y = max(TOP, below) + (12.0 if not tag.empty() else 0.0)
	var width = _place($Word, title, font, Color("c9d0d6") if kind == "whiff" else ink, y)
	var logo = art and kind == "burst" and not compact
	var faded = art and kind == "reversal" and not compact
	$Word.visible = not logo and not faded
	if faded:
		var plain = Art.tex("reversal").get_width()
		faded_at = Vector2(588 - plain if flip else 52, y + 24)  # Strive's own spot, in from the edge
	var tall = art and kind == "punish" and not compact
	if tall:
		width = _capital("P", "UNISH", y)
	if logo:
		_show_logo(y)
	$Tag.visible = not tag.empty()
	if $Tag.visible:
		_place($Tag, tag, tag_font, Color("ffd415") if compact else Color("f4f1e8"), y - 12)
	if art and not compact and not faded:
		var foot = $Word.rect_position.y + $Word.get_font("font").get_ascent()
		if logo:
			Art.banner(_stroke(), "punish", _logo.position.x, _logo.texture.get_width(), 6, _logo.position.y + _logo.texture.get_height() - 7, flip)
		elif tall:
			Art.banner(_stroke(), "punish", _initial.rect_position.x, width, 24, foot, flip)
		else:
			# Under a tag the lower half is the whole word.
			if $Tag.visible:
				width = max(width, $Tag.get_minimum_size().x * $Tag.rect_scale.x)
			Art.banner(_stroke(), "word" if $Tag.visible or font == small_font else "line", 628 - width if flip else 9.0, width, 6, foot - (1 if font == small_font else 3), flip)
	if compact:
		var end = width + 18
		_add_band(-12, end-5, y-2, 15, Color("10141a"))
		_add_band(-12, end-5, y+11, 2, info[2])
		_add_band(end-4, end, y-2, 15, info[3])
		_add_band(end+2, end+4, y-2, 15, info[2])
	visible = true
	var offset = 12.0 if flip else -12.0
	position.x = offset
	modulate.a = 0
	_tween = create_tween()
	_tween.tween_property(self, "position:x", 0.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "modulate:a", 1.0, 0.07)
	_tween.tween_interval(info[1])
	_tween.tween_property(self, "modulate:a", 0.0, 0.17)
	_tween.parallel().tween_property(self, "position:x", offset, 0.17)
	_tween.tween_callback(self, "hide")


# Gold, with an oversized first letter, like the small COUNTER.
func _capital(first: String, rest: String, y: float) -> float:
	if _initial == null:
		_initial = Label.new()
		_initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_initial)
	var fonts = [Art.font(strive, 44 if strive else 36, 1, Art.RIM), Art.font(strive, 29 if strive else 18, 1, Art.RIM)]
	var widths = [fonts[0].get_string_size(first).x - 2, fonts[1].get_string_size(rest).x]
	var x = 628 - widths[0] - widths[1] if flip else 12
	var labels = [_initial, $Word]
	for i in range(2):
		labels[i].text = [first, rest][i]
		labels[i].add_font_override("font", fonts[i])
		labels[i].add_color_override("font_color", GOLD)
		labels[i].rect_scale.x = 1
		labels[i].rect_size = Vector2.ZERO
	_initial.rect_position = Vector2(round(x), y - 4)
	# Strive's first letter hangs a little under the line of the others.
	$Word.rect_position = Vector2(round(x + widths[0]), round(y - 5 + fonts[0].get_ascent() - fonts[1].get_ascent()))
	_initial.visible = true
	return widths[0] + widths[1]


func _stroke() -> Sprite:
	if _brush == null:
		_brush = Sprite.new()
		add_child(_brush)
		move_child(_brush, 0)
	_brush.visible = true
	return _brush


# The BURST lettering from Strive, in place of the typed word.
func _show_logo(y: float) -> void:
	if _logo == null:
		_logo = Art.sprite("burst_big")
		_logo.centered = false
		add_child(_logo)
	_logo.position = Vector2(628 - _logo.texture.get_width() if flip else 12, y - 4)
	_logo.visible = true


func _place(label, title, font, ink, y):
	var like = font
	font = Art.small(strive, like, -1, like.size == 9)
	y += round((like.get_height() - font.get_height()) * 0.5)
	label.add_font_override("font", font)
	label.add_color_override("font_color", ink)
	label.text = title
	label.rect_size = Vector2.ZERO
	var width = label.get_minimum_size().x
	label.rect_scale.x = min(1.0, MAX_WIDTH / max(1.0, width))
	width = min(width, MAX_WIDTH)
	label.rect_position = Vector2(628-width if flip else 9, y)
	return width


func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	for old in $Bands.get_children():
		$Bands.remove_child(old)
		old.queue_free()
	if _logo != null:
		_logo.visible = false
	if _brush != null:
		_brush.visible = false
	if _initial != null:
		_initial.visible = false
	faded_at = null
	visible = false


func _add_band(x0: float, x1: float, top: float, h: float, color: Color) -> void:
	var pts = [Vector2(x0 + 10, top), Vector2(x1 + 10, top), Vector2(x1, top + h), Vector2(x0, top + h)]
	if flip:
		for i in range(4):
			pts[i].x = 640 - pts[i].x
	var p = Polygon2D.new()
	p.polygon = PoolVector2Array(pts)
	p.color = color
	$Bands.add_child(p)
