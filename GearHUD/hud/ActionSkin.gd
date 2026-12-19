extends Reference
# Only paint the existing controls. They retain input, focus, tooltips and layout.
const Face = preload("res://GearHUD/hud/ActionFace.gd")
var _faces = {}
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
				dial.show_dial(di)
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
			if kind == Face.PAD:
				host.move_child(f, 0)
		f.setup(original, kind, font, _plain_font)
		_faces[id] = f
	f.generation = _generation
	return f


func _release(id) -> void:
	var f = _faces[id]
	if is_instance_valid(f):
		f.restore()
		f.get_parent().remove_child(f)
		f.queue_free()
	_faces.erase(id)


func clear() -> void:
	for id in _faces.keys():
		_release(id)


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
	if node.has_method("try_hide_sections") and node.has_node("PanelContainer/Buttons") and node.has_node("Label"):
		var panel = node.get_node("PanelContainer")
		var label = node.get_node("Label")
		if label is Label and panel.rect_size.y >= 12:
			_face(label,label,Face.HEADER,font).show_header(style,node.name,false,label)
			_face(panel,panel,Face.PAD,font).show_pad(style,panel)
		return
	for child in node.get_children():
		if child is Control:
			_extra(child,style,font)
