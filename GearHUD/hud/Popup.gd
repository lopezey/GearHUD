extends Node2D
# PARRY, WHIFF, FREE CANCEL, BURST and SUPER: a word on a slashed band that
# shoots in from the player's side of the screen and back out again.

const KINDS = {
	"super": {"text": "SUPER!", "big": true, "ink": Color("f4f1e8"), "band": Color("d8388a"), "edge": Color("ff8fd0"), "tail": Color("d8388a"), "line": Color(0.847, 0.22, 0.541, 0.45), "hold": 0.6},
	"burst": {"text": "BURST!", "big": true, "ink": Color("f4f1e8"), "band": Color("d99b00"), "edge": Color("1d8df5"), "tail": Color("fff06b"), "hold": 0.55},
	"parry": {"text": "PARRY!", "big": true, "ink": Color("f4f1e8"), "band": Color("1d8df5"), "edge": Color("9fe0ff"), "hold": 0.55},
	"cancel": {"text": "FREE CANCEL", "big": false, "ink": Color("f4f1e8"), "band": Color("6f8c17"), "edge": Color("cfe650"), "hold": 0.45},
	"whiff": {"text": "WHIFF", "big": false, "ink": Color("c9d0d6"), "band": Color("39434d"), "edge": Color("6b7a86"), "hold": 0.3},
}
const PLACE = 104.0        # where the combo number goes
const BELOW_COMBO = 178.0  # used while a combo number is already there
const TAG_BG = Color("160812")
const TAG_INK = Color("ffd415")

export(Font) var big_font = null
export(Font) var small_font = null
export(Font) var tag_font = null
export var flip = false

var _kind = ""
var _word_x = 0.0
var _tag_x = 0.0
var _tween: SceneTreeTween


func _ready() -> void:
	visible = false


func show_kind(kind: String, combo_showing: bool, text_override: String = "", tag: String = "") -> void:
	# Low-priority callouts never wipe a super, burst or parry that is still on screen.
	if visible and kind in ["whiff", "cancel"] and _kind in ["super", "burst", "parry"]:
		return
	if visible and _kind == "parry" and kind == "whiff":
		return
	_kind = kind
	var info = KINDS[kind]
	clear()
	if combo_showing:
		_layout(info, BELOW_COMBO, 104.0, text_override, tag)  # clear of the DI wheel
	else:
		_layout(info, PLACE, 20.0, text_override, tag)
	visible = true
	var off = 260.0 if flip else -260.0
	$Bands.position.x = off
	$Word.rect_position.x = _word_x + off * 0.5
	$Word.modulate.a = 0.0
	$Tag.rect_position.x = _tag_x + off * 0.5
	$Tag.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property($Bands, "position:x", 0.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property($Word, "modulate:a", 1.0, 0.01)
	if $Tag.visible:
		_tween.parallel().tween_property($Tag, "modulate:a", 1.0, 0.01)
		_tween.parallel().tween_property($Tag, "rect_position:x", _tag_x, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property($Word, "rect_position:x", _word_x, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(info.hold)
	_tween.tween_property($Word, "rect_position:x", _word_x + off, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if $Tag.visible:
		_tween.parallel().tween_property($Tag, "rect_position:x", _tag_x + off, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property($Bands, "position:x", off, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(self, "hide")


func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


func _layout(info: Dictionary, y: float, margin: float, text_override: String, tag: String) -> void:
	var label_text = text_override if text_override != "" else info.text
	var use_big = info.big and label_text.length() <= 14
	$Word.add_font_override("font", big_font if use_big else small_font)
	$Word.add_color_override("font_color", info.ink)
	$Word.text = label_text
	$Word.rect_size = Vector2.ZERO
	var size = $Word.get_minimum_size()
	_word_x = 640 - margin - size.x if flip else margin
	$Word.rect_position = Vector2(_word_x, y)
	for old in $Bands.get_children():
		$Bands.remove_child(old)
		old.queue_free()
	# Big words overhang their band; small ones sit inside it.
	var top = y + (size.y * 0.5 - 5 if use_big else 0.0)
	var h = 16.0 if info.has("line") and use_big else (14.0 if use_big else size.y)
	var end = margin + size.x + 6
	var tail = info.get("tail", info.band)
	if info.has("line"):
		var line = Polygon2D.new()
		line.color = info.line
		line.polygon = PoolVector2Array([Vector2(0, top + 6), Vector2(640, top + 6), Vector2(640, top + 10), Vector2(0, top + 10)])
		$Bands.add_child(line)
	for b in [[-60, end, info.band], [end + 4, end + 12, info.edge], [end + 16, end + 20, tail]]:
		_add_band(b[0], b[1], top, h, b[2])
	if tag != "":
		$Tag.visible = true
		$Tag.add_font_override("font", tag_font)
		$Tag.add_color_override("font_color", TAG_INK)
		$Tag.text = tag
		$Tag.rect_size = Vector2.ZERO
		var tsz = $Tag.get_minimum_size()
		_tag_x = 640 - margin - tsz.x if flip else margin
		var ty = y - 10.0
		$Tag.rect_position = Vector2(_tag_x, ty)
		_add_band(margin - 6.0, margin + tsz.x + 6.0, ty - 1.0, tsz.y + 2.0, TAG_BG)
	else:
		$Tag.visible = false


func _add_band(x0: float, x1: float, top: float, h: float, color: Color) -> void:
	var pts = [Vector2(x0 + 10, top), Vector2(x1 + 10, top), Vector2(x1, top + h), Vector2(x0, top + h)]
	if flip:
		for i in range(4):
			pts[i].x = 640 - pts[i].x
	var p = Polygon2D.new()
	p.polygon = PoolVector2Array(pts)
	p.color = color
	$Bands.add_child(p)
