extends Reference
# Only paint the existing controls. They retain input, focus, tooltips and layout.
const Face = preload("res://GearHUD/hud/ActionFace.gd")
var _faces = {}
var _slider_themes = {}
var _pad_layout = {}
var _prepped_rows = {}
var _slider_theme_cache = {}
var _generation = 0
var _plain_font


func refresh(main, style: int, font: Font, di_on: bool, extras: bool) -> void:
	if _plain_font == null:
		_plain_font = font.duplicate()
		_plain_font.outline_size = 0
	_generation += 1
	for side in [1, 2]:
		var row = main.get_node_or_null("%%P%dActionButtons" % side)
		if row == null or not row.is_visible_in_tree():
			continue
		var turns = row.get_node_or_null("%TurnButtons")
		if turns == null or not turns.is_visible_in_tree():
			continue
		if di_on:
			var di = row.get_node_or_null("%DI")
			if di != null and di.is_visible_in_tree() and di.has_node("PlotPanelNub"):
				var dial = _face(di, di.panel, Face.DIAL, font, true)
				dial.show_dial(di, false, style)
		if extras:
			var rid = row.get_instance_id()
			if not _prepped_rows.has(rid) and row.get("buttons") != null:
				_prepped_rows[rid] = row
				if is_instance_valid(row.fighter_extra):
					_prep_pads(row.fighter_extra)
				for b in row.buttons:
					if is_instance_valid(b) and is_instance_valid(b.get("data_node")):
						_prep_pads(b.data_node)
		if extras and is_instance_valid(row.fighter_extra):
			_extra(row.fighter_extra, style, font)
		var picked = row.current_button
		var has_pick = is_instance_valid(picked) and picked != row.continue_button and picked.is_visible_in_tree()
		if extras and has_pick and is_instance_valid(picked.get("data_node")):
			_extra(picked.data_node, style, font)
		for cat in row.button_category_containers.values():
			if not is_instance_valid(cat) or not cat.is_visible_in_tree():
				continue
			var head = cat.get_node_or_null("VBoxContainer/CenterContainer")
			if head == null or not head.has_node("Label"):
				continue
			var label = head.get_node("Label")
			var active = has_pick and picked.container == cat
			var face = _face(head, label, Face.HEADER, font)
			face.show_header(style, cat.category_name, active, label)
		if has_pick and picked.has_node("Button"):
			var mark = _face(picked.get_node("Button"), null, Face.MARK, font)
			mark.show_mark(style)
		for btn in turns.get_children():
			if not btn is BaseButton or not btn.visible:
				continue
			if btn != row.continue_button and not btn.name in ["SelectButton", "FeintButton", "ReverseButton", "UndoButton"]:
				continue
			var face = _face(btn, btn, Face.TURN, font, btn == row.continue_button)
			face.show_turn(style, btn, btn == row.continue_button, picked == btn)
	# Matches rebuild the category containers and Hold button. Release stale nodes.
	for id in _faces.keys():
		var f = _faces[id]
		if not is_instance_valid(f) or f.generation != _generation:
			_release(id)
	for id in _slider_themes.keys():
		if not is_instance_valid(_slider_themes[id][0]):
			_slider_themes.erase(id)
	for id in _pad_layout.keys():
		if not is_instance_valid(_pad_layout[id][0]):
			_pad_layout.erase(id)
	for id in _prepped_rows.keys():
		if not is_instance_valid(_prepped_rows[id]):
			_prepped_rows.erase(id)


func _face(host, original, kind, font, sibling = false):
	var id = host.get_instance_id()
	var f = _faces.get(id)
	if not is_instance_valid(f):
		f = Face.new()
		f.name = "GearActionFace"
		# Hold receives a cyan parent tint in vanilla. Draw beside it so
		# that tint cannot turn the gold selection green.
		if sibling:
			host.get_parent().add_child(f)
			if kind == Face.DIAL:
				f.show_behind_parent = true
				host.get_parent().move_child(f, 0)
		else:
			host.add_child(f)
			if kind == Face.PAD or kind == Face.DIAL:
				if kind == Face.DIAL:
					f.show_behind_parent = true
				host.move_child(f, 0)
		f.setup(original, kind, font, _plain_font)
		_faces[id] = f
	f.generation = _generation
	return f


func _release(id) -> void:
	var f = _faces[id]
	if is_instance_valid(f):
		f.restore()
		if f.get_parent() != null:
			f.get_parent().remove_child(f)
		f.queue_free()
	_faces.erase(id)


func clear() -> void:
	for id in _faces.keys():
		_release(id)
	for id in _slider_themes:
		var entry = _slider_themes[id]
		if is_instance_valid(entry[0]):
			entry[0].theme = entry[1]
	_slider_themes.clear()
	for id in _pad_layout:
		var entry = _pad_layout[id]
		if is_instance_valid(entry[0]):
			entry[0].size_flags_horizontal = entry[1]
			entry[0].rect_min_size = entry[2]
	_pad_layout.clear()
	_prepped_rows.clear()


func _get_slider_theme(style: int) -> Theme:
	var roman = style == Face.ROMAN
	var key = 1 if roman else 0
	if not _slider_theme_cache.has(key):
		var t = Theme.new()
		var bg = StyleBoxFlat.new()
		bg.bg_color = Color(0.05, 0.11, 0.15, 0.78) if roman else Color(0.086, 0.098, 0.141, 0.75)
		bg.border_color = Color(0.133, 0.376, 0.471, 0.85) if roman else Color(0.255, 0.306, 0.353, 0.80)
		bg.border_width_top = 1
		bg.border_width_bottom = 1
		bg.border_width_left = 1
		bg.border_width_right = 1
		bg.content_margin_top = 3
		bg.content_margin_bottom = 3
		var fill = StyleBoxFlat.new()
		fill.bg_color = Color("65e6ff") if roman else Color("c4182a")
		fill.content_margin_top = 3
		fill.content_margin_bottom = 3
		var hi = StyleBoxFlat.new()
		hi.bg_color = Color("f4f1e8") if roman else Color("ffd415")
		hi.content_margin_top = 3
		hi.content_margin_bottom = 3
		t.set_stylebox("slider", "HSlider", bg)
		t.set_stylebox("grabber_area", "HSlider", fill)
		t.set_stylebox("grabber_area_highlight", "HSlider", hi)
		var ob_n = StyleBoxFlat.new()
		ob_n.bg_color = Color(0.05, 0.11, 0.15, 0.82) if roman else Color(0.08, 0.09, 0.12, 0.80)
		ob_n.border_color = Color("226078") if roman else Color("414e5a")
		ob_n.border_width_top = 1
		ob_n.border_width_bottom = 1
		ob_n.border_width_left = 2
		ob_n.border_width_right = 1
		ob_n.content_margin_left = 4
		ob_n.content_margin_right = 4
		var ob_h = ob_n.duplicate()
		ob_h.bg_color = Color(0.07, 0.20, 0.24, 0.90) if roman else Color(0.22, 0.06, 0.09, 0.88)
		ob_h.border_color = Color("65e6ff") if roman else Color("c4182a")
		t.set_stylebox("normal", "OptionButton", ob_n)
		t.set_stylebox("hover", "OptionButton", ob_h)
		t.set_stylebox("focus", "OptionButton", ob_h)
		t.set_stylebox("pressed", "OptionButton", ob_h)
		t.set_stylebox("panel", "PopupMenu", ob_n)
		t.set_stylebox("hover", "PopupMenu", ob_h)
		_slider_theme_cache[key] = t
	return _slider_theme_cache[key]


func _prep_pads(node) -> void:
	if not node is Control:
		return
	if node.has_method("try_hide_sections") and node.has_node("PanelContainer/Buttons") and node.has_node("Label"):
		var panel = node.get_node("PanelContainer")
		var pid = panel.get_instance_id()
		if not _pad_layout.has(pid):
			_pad_layout[pid] = [panel, panel.size_flags_horizontal, panel.rect_min_size]
		if panel.rect_min_size.x < 52.0:
			panel.rect_min_size = Vector2(52.0, panel.rect_min_size.y)
		if panel.size_flags_horizontal != Control.SIZE_SHRINK_CENTER:
			panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		return
	for child in node.get_children():
		if child is Control:
			_prep_pads(child)


# Only decorate standard fighter controls. Never replace a mod's custom script
# or traverse its hidden input choices as if they were live buttons.
func _extra(node, style, font) -> void:
	if not node is Control or not node.is_visible_in_tree():
		return
	if node is CheckButton:
		var width = font.get_string_size(node.text.strip_edges()).x
		var room = node.rect_size.x - (34 if node.icon != null else 16)
		if width > 0 and width <= room and node.rect_size.y >= 11:
			_face(node,node,Face.TURN,font).show_turn(style,node,false,false)
		return
	if node is Button and node.toggle_mode and node.rect_size.y >= 11:
		var width = font.get_string_size(node.text.strip_edges()).x
		var room = node.rect_size.x - (20 if node.icon != null else 8)
		if width > 0 and width <= room:
			_face(node,node,Face.TURN,font).show_turn(style,node,false,false)
		return
	if node is OptionButton or node is HSlider:
		var nid = node.get_instance_id()
		if not _slider_themes.has(nid):
			_slider_themes[nid] = [node, node.theme]
		var st = _get_slider_theme(style)
		if node.theme != st:
			node.theme = st
		return
	if node.has_node("PlotPanel") and node.has_node("PlotPanelNub") and node.has_node("Label"):
		_face(node, null, Face.DIAL, font, false).show_dial(node, true, style)
		return
	if node.has_method("try_hide_sections") and node.has_node("PanelContainer/Buttons") and node.has_node("Label"):
		var panel = node.get_node("PanelContainer")
		var label = node.get_node("Label")
		if label is Label and panel.rect_size.y >= 12:
			var pid = panel.get_instance_id()
			if not _pad_layout.has(pid):
				_pad_layout[pid] = [panel, panel.size_flags_horizontal, panel.rect_min_size]
			if panel.rect_min_size.x < 52.0:
				panel.rect_min_size = Vector2(52.0, panel.rect_min_size.y)
			if panel.size_flags_horizontal != Control.SIZE_SHRINK_CENTER:
				panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_face(label,label,Face.HEADER,font).show_header(style,label.text,false,label)
			_face(panel,panel,Face.PAD,font).show_pad(style,panel)
		return
	for child in node.get_children():
		if child is Control:
			_extra(child,style,font)
