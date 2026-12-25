extends Node2D
# Mirror the game's displayed move and advantage values, including replay text.
const Art = preload("res://GearHUD/Art.gd")
const BONE = Color("f4f1e8")
const INK = Color("0b0c10")
var _font
var _number
var _pixel_font
var _pixel_number = Art.font(false, 18, 1, INK)
var _strive = null
var _painted = false
var _moves = {1: [], 2: []}
var _values = ["", ""]
var _bar_y = 257.0
var _drop = 0


func setup(font: Font) -> void:
	_pixel_font = font
	set_strive(true)


func set_strive(on: bool) -> void:
	if on != _strive:
		_strive = on
		_font = Art.small(on, _pixel_font)
		_number = Art.small(on, _pixel_number)
		update()


# Strive's faint banner behind the feet of the letters, in place of the slanted plate.
func set_art(on: bool) -> void:
	if on != _painted:
		_painted = on
		update()


# The played move sits below the super meter when that is under the burst bar.
func set_drop(y) -> void:
	if y != _drop:
		_drop = y
		update()


func show_move(side, source, title, data, active) -> void:
	var state = [source.texture, title.text, data.text] if active and source.is_visible_in_tree() else []
	if state != _moves[side]:
		_moves[side] = state
		update()


func show_advantage(frame, block, bar_y) -> void:
	if _values[0] != frame or _values[1] != block or _bar_y != bar_y:
		_values = [frame, block]
		_bar_y = bar_y
		update()


func _strip(x,y,w,h,k,c):
	draw_colored_polygon(PoolVector2Array([Vector2(x+k,y),Vector2(x+w,y),
		Vector2(x+w-k,y+h),Vector2(x,y+h)]), c)


func _text(font, text, x, y, color, limit):
	if text.empty():
		return
	var width = font.get_string_size(text).x
	var ratio = min(1.0, limit / max(1.0, width))
	draw_set_transform(Vector2(x,y), 0, Vector2(ratio,1))
	draw_string(font, Vector2(-floor(width/2),font.get_ascent()-floor(font.get_height()/2)), text, color)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _draw():
	for side in [1,2]:
		var m = _moves[side]
		if m.empty():
			continue
		var sign_ = 1 if side == 1 else -1
		var pos = Vector2(239 if side == 1 else 401,56+_drop)
		draw_set_transform(pos,0,Vector2(sign_,1))
		if _painted:
			draw_texture(Art.tex("brush_move"), Vector2(-62, -6), Art.BANNER)
		else:
			_strip(-49,-10,97,20,7,Color("39434d"))
			_strip(-47,-9,94,18,6,INK)
			_strip(-48,-9,24,18,6,Color("662031"))
			_strip(-49,7,84,3,5,Color("c4182a"))
			_strip(32,7,6,3,2,Color("ffd415"))
			_strip(39,7,3,3,2,Color("ffd415"))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if m[0] != null:
			draw_texture_rect(m[0],Rect2(pos.x-35*sign_-8,46+_drop,16,16),false)
		_text(_font,m[1],pos.x+9*sign_,55+_drop,BONE,64.0)
		_text(_font,m[2],pos.x,72+_drop,BONE,98.0)
	var y = min(239, _bar_y - 18)
	for i in [0,1]:
		var value = _values[i]
		if value.empty():
			continue
		var positive = value.begins_with("+")
		var tint = Color("65e6ff") if positive else Color("ff555f")
		draw_set_transform(Vector2(320,y),0,Vector2.ONE)
		_strip(-62,-9,124,18,7,Color("39434d"))
		_strip(-60,-8,120,16,6,INK)
		_strip(-60,6,83,2,3,tint)
		_strip(18,-8,42,16,6,Color("104367") if positive else Color("87132a"))
		_strip(57,-8,6,16,6,tint)
		_strip(60,-8,10,16,6,tint)
		_text(_font,"FRAME ADV." if i == 0 else "BLOCK ADV.",301,y,BONE,68.0)
		_text(_number,value,358,y,tint,38.0)
		y -= 20
