extends Node2D
# A backdrop under the native settings panel. The game still owns every value.
const INK = Color("0b0c10")
const RED = Color("d51e3b")
var panel
var scroll
var rows
var toggle
var compact = false
var drawer = false
var _skin = null
var _overrides = []
var _original
var _orig_panel_idx = -1
var _last_draw_sig = []

func _style(control, key, color):
	var prev = control.get_stylebox(key) if control.has_stylebox_override(key) else null
	_overrides.append([control,key,prev])
	var box = StyleBoxFlat.new()
	box.bg_color = Color(color)
	box.content_margin_left = 2
	box.content_margin_right = 2
	control.add_stylebox_override(key,box)

func _button(control,color):
	_style(control,"normal",color)
	_style(control,"hover","654e80")
	_style(control,"pressed","803043")

func setup(css,skin):
	name = "GearMatchRules"
	for child in css.get_children():
		if child != self and (child.name.begins_with("GearMatchRules") or child.get_script() == get_script()):
			if child.has_method("clear"):
				child.clear()
			else:
				css.remove_child(child)
				child.queue_free()
	_skin = skin
	panel = css.game_settings_panel_container
	scroll = panel.get_node("VBoxContainer/ScrollContainer")
	rows = panel.get_node("%GameSettingsContainer")
	drawer = skin.style > 0
	compact = drawer
	if drawer:
		_orig_panel_idx = panel.get_index()
		var above = max(css.scroll_container.get_index(), css.searchBar.get_index())
		if _orig_panel_idx < above:
			css.move_child(panel, above)
	css.add_child(self)
	css.move_child(self,panel.get_index())
	_original = scroll.scroll_vertical
	toggle = Button.new()
	toggle.rect_position = Vector2(222,3)
	toggle.rect_size = Vector2(190,16)
	toggle.self_modulate.a = 0
	toggle.hint_tooltip = "Expand match rules" if compact else "Collapse match rules"
	add_child(toggle)
	toggle.connect("pressed",self,"_toggle")
	if skin._other:
		skin._fade(css._rules_btn)
		skin._apply_value(css._rules_btn,"mouse_filter",Control.MOUSE_FILTER_IGNORE)
	for row in rows.get_children():
		if not row is HBoxContainer or row.get_child_count()==0:
			continue
		skin._apply_value(row,"rect_min_size",Vector2(row.rect_min_size.x,max(13,row.rect_min_size.y)))
		var first = row.get_child(0)
		if first is Label:
			skin._apply_value(first,"rect_min_size",Vector2(max(first.rect_min_size.x,100),first.rect_min_size.y))
		for n in row.get_children():
			if n is SpinBox:
				skin._fade(n)
				var edit = n.get_line_edit()
				_style(edit,"normal","303441")
				skin._apply_value(edit,"align",LineEdit.ALIGN_CENTER)
			elif n is HSlider:
				_style(n,"slider","161924")
				n.get_stylebox("slider").content_margin_top = 3
				_style(n,"grabber_area","aca1fe")
				n.get_stylebox("grabber_area").content_margin_top = 3
				_style(n,"grabber_area_highlight","fe797f")
	var formats = panel.get_node("%GameFormats")
	_button(formats,"3f3256")
	skin._apply_value(formats,"align",Button.ALIGN_CENTER)
	var save = panel.get_node("%SaveButton")
	_button(save,"d51e3b")
	skin._apply_value(save,"rect_min_size",Vector2(46,13))
	_style(panel.get_node("%LineEdit"),"normal","22242d")

func _toggle():
	compact = not compact
	toggle.hint_tooltip = "Expand match rules" if compact else "Collapse match rules"
	_last_draw_sig = []

func refresh(skin):
	if not is_instance_valid(panel):
		return
	visible = panel.visible
	if visible:
		skin._place(panel,225,-500 if compact else 21,184,140)
		var sig = [compact, scroll.scroll_vertical, rows.get_child_count()]
		if sig != _last_draw_sig:
			_last_draw_sig = sig
			update()

func clear():
	for item in _overrides:
		if is_instance_valid(item[0]):
			if item[2] == null:
				item[0].remove_stylebox_override(item[1])
			else:
				item[0].add_stylebox_override(item[1],item[2])
	if is_instance_valid(scroll):
		scroll.scroll_vertical = _original
	var parent = get_parent()
	if parent != null:
		parent.remove_child(self)
		if _orig_panel_idx >= 0 and is_instance_valid(panel) and panel.get_parent() == parent:
			parent.move_child(panel, min(_orig_panel_idx, parent.get_child_count() - 1))
	queue_free()

func _draw():
	if compact:
		if drawer:
			return
		draw_rect(Rect2(222,3,190,68),INK)
		draw_rect(Rect2(238,65,164,104),INK)
		draw_rect(Rect2(225,53,184,15),Color("252733"))
		return
	draw_rect(Rect2(222,3,190,160),INK)
	draw_rect(Rect2(262,163,116,7),INK)
	var index = 0
	var clip = Rect2(scroll.rect_global_position-global_position,scroll.rect_size)
	for row in rows.get_children():
		if not row.visible or row.rect_size.y < 1:
			continue
		var r = Rect2(row.rect_global_position-global_position,row.rect_size).clip(clip)
		if r.size.x > 0 and r.size.y > 0:
			draw_rect(r,Color("171820") if index%2==0 else Color("20212b"))
		index += 1
	if drawer and _skin != null:
		draw_colored_polygon(PoolVector2Array([Vector2(225,3),Vector2(417,3),Vector2(411,19),Vector2(219,19)]),RED)
		var btn_c = Color("fe797f") if toggle.is_hovered() else Color("801127")
		draw_colored_polygon(PoolVector2Array([Vector2(398,3),Vector2(417,3),Vector2(411,19),Vector2(392,19)]),btn_c)
		var f = _skin._small
		var tw = f.get_string_size("MATCH RULES").x
		draw_string(f,Vector2(round(315-tw*0.5),round(11+f.get_ascent()-f.get_height()*0.5)),"MATCH RULES",Color("f4f1e8"))
		var mw = f.get_string_size("-").x
		draw_string(f,Vector2(round(404-mw*0.5),round(11+f.get_ascent()-f.get_height()*0.5)),"-",Color("f4f1e8"))

func captions(skin):
	if not visible:
		return
	if drawer and not compact:
		return
	skin._bar(219,3,192,16,6,RED)
	skin._bar(392,3,19,16,6,Color("801127") if not toggle.is_hovered() else Color("fe797f"))
	skin._text("MATCH RULES",315,11)
	skin._text("+" if compact else "-",404,11)
	if drawer:
		return
	if not compact:
		for row in rows.get_children():
			if not row.visible or row.get_child_count()<2 or not (row.get_child(1) is SpinBox):
				continue
			var spin = row.get_child(1)
			var p = spin.rect_global_position-global_position+Vector2(spin.rect_size.x-5,spin.rect_size.y/2)
			if p.y>=26 and p.y<=128:
				skin._bar(p.x-2,p.y-4,4,1,0,Color("acafff"))
				skin._bar(p.x-1,p.y-5,2,3,0,Color("acafff"))
				skin._bar(p.x-2,p.y+3,4,1,0,Color("fe797f"))
		return
	var meter = str(panel.get_node("%StartingMeter").value)
	if panel.get_node("%AsymmetricalHealthMeter").pressed:
		meter = str(panel.get_node("%P1Meter").value)+" / "+str(panel.get_node("%P2Meter").value)
	var values = [str(panel.get_node("%GameLength").value),str(panel.get_node("%CharDist").value),meter]
	for i in range(3):
		var x = 257+62*i
		skin._text(["ROUND","DISTANCE","METER"][i],x,31,59,Color("acafff"))
		skin._text(values[i],x,44,59)
	skin._text(panel.get_node("%GameFormats").text.to_upper(),316,60,172)
