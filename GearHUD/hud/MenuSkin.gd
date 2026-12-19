extends Reference
# Applies reversible Strive themes to the in-match Pause Menu, Post-Match overlay,
# Bottom Utility Strip, and Replay Controls. F2 / disable restores vanilla themes.

const INK = Color("0b0c10")
const BONE = Color("f4f1e8")
const RED = Color("c4182a")
const GOLD = Color("ffd415")
const WING = Color("380f18")
const CYAN = Color("65e6ff")
const TEAL = Color("13343d")
const STEEL = Color("226078")

var _saved = {}
var _saved_sb = []
var _strip_saved = {}
var _strip_mode = -1
var _strip_themes = {}
var _roman_menu = null
var _roman_tbar = null
var _roman_body = null
var _gear_menu = null
var _gear_tbar = null
var _gear_body = null
var _applied = false
var _font = null


func _box(bg, border = null, top = 1, left = 1, right = 1, bottom = 1, pad_x = 6, pad_y = 2):
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	if border != null:
		s.border_color = border
		s.border_width_top = top
		s.border_width_left = left
		s.border_width_right = right
		s.border_width_bottom = bottom
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _save_and_set(node, prop: String, value) -> void:
	if not is_instance_valid(node):
		return
	var nid = node.get_instance_id()
	if not _saved.has(nid):
		_saved[nid] = [node, {}]
	if not _saved[nid][1].has(prop):
		_saved[nid][1][prop] = node.get(prop)
	if node.get(prop) != value:
		node.set(prop, value)


func _save_sb(node, key: String, box) -> void:
	if not is_instance_valid(node):
		return
	var prev = node.get_stylebox(key) if node.has_stylebox_override(key) else null
	_saved_sb.append([node, key, prev])
	node.add_stylebox_override(key, box)


func _style_window(win, menu_t, pad_x = 5, pad_y = 4) -> void:
	if win == null:
		return
	_save_and_set(win, "theme", menu_t)
	_save_and_set(win, "self_modulate", Color(1, 1, 1, 0.94))
	var tbar = win.get_node_or_null("VBoxContainer/TitleBar")
	if tbar != null:
		var bt = Theme.new()
		bt.default_font = _font
		bt.set_stylebox("panel", "Panel", _box(RED, null, 0, 0, 0, 0, 4, 1))
		bt.set_color("font_color", "Label", Color.white)
		_save_and_set(tbar, "theme", bt)
		_save_and_set(tbar, "self_modulate", Color(1, 1, 1, 0.96))
	var body = win.get_node_or_null("VBoxContainer/Contents")
	if body != null:
		var body_t = _menu_theme(5, 1)
		body_t.set_stylebox("panel", "PanelContainer", _box(INK, null, 0, 0, 0, 0, pad_x, pad_y))
		_save_and_set(body, "theme", body_t)
		_save_and_set(body, "self_modulate", Color(1, 1, 1, 0.94))


func _menu_theme(pad_x = 6, pad_y = 2) -> Theme:
	var t = Theme.new()
	t.default_font = _font
	var panel = _box(INK, RED, 3, 1, 1, 1, 6, 6)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	var btn_n = _box(Color("14161e"), Color("414552"), 1, 2, 1, 1, pad_x, pad_y)
	var btn_h = _box(WING, RED, 1, 3, 1, 1, pad_x, pad_y)
	var btn_p = _box(RED.darkened(0.2), Color.white, 1, 3, 1, 1, pad_x, pad_y)
	var btn_d = _box(Color("101218"), Color("282b34"), 1, 2, 1, 1, pad_x, pad_y)
	for cls in ["Button", "CheckButton"]:
		t.set_stylebox("normal", cls, btn_n)
		t.set_stylebox("hover", cls, btn_h)
		t.set_stylebox("focus", cls, btn_h)
		t.set_stylebox("pressed", cls, btn_p)
		t.set_stylebox("disabled", cls, btn_d)
		t.set_color("font_color", cls, BONE)
		t.set_color("font_color_hover", cls, Color.white)
		t.set_color("font_color_focus", cls, Color.white)
		t.set_color("font_color_pressed", cls, Color.white)
		t.set_color("font_color_disabled", cls, Color("5e6270"))
	var le_n = _box(Color("14161e"), Color("414552"), 1, 2, 1, 1, 5, 2)
	var le_f = _box(Color("19141c"), RED, 1, 3, 1, 1, 5, 2)
	t.set_stylebox("normal", "LineEdit", le_n)
	t.set_stylebox("focus", "LineEdit", le_f)
	t.set_color("font_color", "LineEdit", Color.white)
	t.set_color("cursor_color", "LineEdit", RED)
	t.set_color("selection_color", "LineEdit", WING)
	var sl_bg = _box(Color("161924"), null, 0, 0, 0, 0, 0, 3)
	var sl_fill = _box(RED, null, 0, 0, 0, 0, 0, 3)
	var sl_hi = _box(Color("ff5a6a"), null, 0, 0, 0, 0, 0, 3)
	t.set_stylebox("slider", "HSlider", sl_bg)
	t.set_stylebox("grabber_area", "HSlider", sl_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", sl_hi)
	t.set_color("font_color", "Label", BONE)
	return t


func _primary_button_theme() -> Theme:
	var t = _menu_theme(10, 3)
	t.set_stylebox("normal", "Button", _box(RED, GOLD, 1, 3, 3, 1, 10, 3))
	t.set_stylebox("hover", "Button", _box(RED.lightened(0.12), Color.white, 1, 3, 3, 1, 10, 3))
	t.set_stylebox("focus", "Button", _box(RED.lightened(0.12), GOLD, 1, 3, 3, 1, 10, 3))
	t.set_stylebox("pressed", "Button", _box(RED.darkened(0.25), GOLD, 1, 3, 3, 1, 10, 3))
	t.set_color("font_color", "Button", Color.white)
	return t


func _strip_theme(roman = false) -> Theme:
	var t = Theme.new()
	t.default_font = _font
	var btn_n = _box(Color("0c151c") if roman else Color("11131a"), STEEL if roman else Color("3a3e4c"), 1, 2, 1, 1, 4, 1)
	var btn_h = _box(TEAL if roman else WING, CYAN if roman else RED, 1, 2, 1, 1, 4, 1)
	var btn_p = _box(STEEL if roman else RED.darkened(0.2), Color.white, 1, 2, 1, 1, 4, 1)
	var btn_d = _box(Color("090d11") if roman else Color("0b0c10"), Color("182d36") if roman else Color("22252e"), 1, 1, 1, 1, 4, 1)
	for cls in ["Button", "CheckButton"]:
		t.set_stylebox("normal", cls, btn_n)
		t.set_stylebox("hover", cls, btn_h)
		t.set_stylebox("focus", cls, btn_h)
		t.set_stylebox("pressed", cls, btn_p)
		t.set_stylebox("disabled", cls, btn_d)
		t.set_color("font_color", cls, CYAN if roman else BONE)
		t.set_color("font_color_hover", cls, Color.white)
		t.set_color("font_color_focus", cls, Color.white)
		t.set_color("font_color_pressed", cls, Color.white)
		t.set_color("font_color_disabled", cls, Color("48606a") if roman else Color("585c6a"))
	return t


func _roman_window_themes() -> void:
	if _roman_menu != null:
		return
	var t = Theme.new()
	t.default_font = _font
	var panel = _box(Color("090e13"), CYAN, 2, 1, 1, 1, 6, 6)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	var btn_n = _box(Color("0c151c"), STEEL, 1, 2, 1, 1, 5, 1)
	var btn_h = _box(TEAL, CYAN, 1, 3, 1, 1, 5, 1)
	var btn_p = _box(STEEL, Color.white, 1, 3, 1, 1, 5, 1)
	var btn_d = _box(Color("090d11"), Color("182d36"), 1, 2, 1, 1, 5, 1)
	for cls in ["Button", "CheckButton"]:
		t.set_stylebox("normal", cls, btn_n)
		t.set_stylebox("hover", cls, btn_h)
		t.set_stylebox("focus", cls, btn_h)
		t.set_stylebox("pressed", cls, btn_p)
		t.set_stylebox("disabled", cls, btn_d)
		t.set_color("font_color", cls, BONE)
		t.set_color("font_color_hover", cls, Color.white)
		t.set_color("font_color_focus", cls, Color.white)
		t.set_color("font_color_pressed", cls, Color.white)
		t.set_color("font_color_disabled", cls, Color("48606a"))
	t.set_stylebox("normal", "LineEdit", _box(Color("0c151c"), STEEL, 1, 2, 1, 1, 5, 2))
	t.set_stylebox("focus", "LineEdit", _box(TEAL, CYAN, 1, 3, 1, 1, 5, 2))
	t.set_color("font_color", "LineEdit", Color.white)
	t.set_color("cursor_color", "LineEdit", CYAN)
	t.set_color("selection_color", "LineEdit", TEAL)
	t.set_stylebox("slider", "HSlider", _box(Color("0c151c"), null, 0, 0, 0, 0, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", _box(CYAN, null, 0, 0, 0, 0, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(Color.white, null, 0, 0, 0, 0, 0, 3))
	t.set_color("font_color", "Label", BONE)
	_roman_menu = t
	_roman_tbar = Theme.new()
	_roman_tbar.default_font = _font
	_roman_tbar.set_stylebox("panel", "Panel", _box(TEAL, CYAN, 0, 0, 0, 2, 4, 1))
	_roman_tbar.set_color("font_color", "Label", CYAN)
	_roman_body = t.duplicate()
	_roman_body.set_stylebox("panel", "PanelContainer", _box(Color("090e13"), null, 0, 0, 0, 0, 4, 3))
	_gear_menu = _menu_theme(6, 2)
	_gear_tbar = Theme.new()
	_gear_tbar.default_font = _font
	_gear_tbar.set_stylebox("panel", "Panel", _box(RED, null, 0, 0, 0, 0, 4, 1))
	_gear_tbar.set_color("font_color", "Label", Color.white)
	_gear_body = _menu_theme(5, 1)
	_gear_body.set_stylebox("panel", "PanelContainer", _box(INK, null, 0, 0, 0, 0, 4, 3))


func apply(main, font) -> void:
	if _applied or not is_instance_valid(main):
		return
	_applied = true
	_font = font if font != null else preload("res://ui/default_font.tres")
	var menu_t = _menu_theme(6, 2)
	var primary_t = _primary_button_theme()

	# 1. Pause Menu (Esc)
	var pause = main.get_node_or_null("UILayer/GameUI/PausePanel")
	if pause != null:
		_save_and_set(pause, "theme", menu_t)
		var resume = pause.get_node_or_null("VBoxContainer/ResumeButton")
		if resume != null:
			_save_and_set(resume, "theme", primary_t)

	# 2. Post-Match Overlay (Rematch / Quit)
	var post = main.get_node_or_null("UILayer/PostGameButtons")
	if post != null:
		_save_and_set(post, "theme", menu_t)
		var rematch = post.get_node_or_null("RematchButton")
		if rematch != null:
			_save_and_set(rematch, "theme", primary_t)

	# 3. Bottom Utility Strip + Prediction/Nudge windows (follow Gear / Roman Cancel / Vanilla)
	set_strip(main, 0)

	# 4. Replay Controls window
	_style_window(main.get_node_or_null("UILayer/ReplayControls"), menu_t, 5, 4)

	# 5. In-Match Chat Box
	var chat = main.get_node_or_null("UILayer/ChatWindow")
	if chat != null:
		_style_window(chat, menu_t, 4, 3)
		var le = chat.get_node_or_null("%LineEdit")
		if le != null:
			_save_sb(le, "normal", _box(Color("14161e"), Color("414552"), 1, 2, 1, 1, 4, 1))
			_save_sb(le, "focus", _box(Color("19141c"), RED, 1, 3, 1, 1, 4, 1))
		var send = chat.get_node_or_null("%SendButton")
		if send != null:
			_save_and_set(send, "theme", primary_t)

	# 6. Online Undo request dialog
	var undo_req = main.get_node_or_null("UILayer/ResimRequestScreen/RequestUndoPanel")
	if undo_req != null:
		_save_and_set(undo_req, "theme", menu_t)


func _strip_save(node, prop: String) -> void:
	var nid = node.get_instance_id()
	if not _strip_saved.has(nid):
		_strip_saved[nid] = [node, {}]
	if not _strip_saved[nid][1].has(prop):
		_strip_saved[nid][1][prop] = node.get(prop)


func set_strip(main, mode: int) -> void:
	if mode == _strip_mode or not is_instance_valid(main):
		return
	_strip_mode = mode
	if mode == 2:
		for id in _strip_saved:
			var entry = _strip_saved[id]
			if is_instance_valid(entry[0]):
				for prop in entry[1]:
					entry[0].set(prop, entry[1][prop])
		_strip_saved.clear()
		return
	var roman = (mode == 1)
	if not _strip_themes.has(mode):
		_strip_themes[mode] = _strip_theme(roman)
	var strip = main.get_node_or_null("UILayer/GameUI/BottomBar/OptionsBarContainer/OptionsBar")
	if strip != null:
		_strip_save(strip, "theme")
		strip.theme = _strip_themes[mode]
		for child in strip.get_children():
			if child is Button and not (child is CheckButton):
				_strip_save(child, "flat")
				child.flat = false
	_roman_window_themes()
	var win_t = _roman_menu if roman else _gear_menu
	var bar_t = _roman_tbar if roman else _gear_tbar
	var body_t = _roman_body if roman else _gear_body
	for path in ["UILayer/GameUI/MobilePredictionPanel", "UILayer/GameUI/MobileNudgeWindow"]:
		var win = main.get_node_or_null(path)
		if win == null:
			continue
		_strip_save(win, "theme")
		_strip_save(win, "self_modulate")
		win.theme = win_t
		win.self_modulate = Color(1, 1, 1, 0.94)
		var tbar = win.get_node_or_null("VBoxContainer/TitleBar")
		if tbar != null:
			_strip_save(tbar, "theme")
			_strip_save(tbar, "self_modulate")
			tbar.theme = bar_t
			tbar.self_modulate = Color(1, 1, 1, 0.96)
		var body = win.get_node_or_null("VBoxContainer/Contents")
		if body != null:
			_strip_save(body, "theme")
			_strip_save(body, "self_modulate")
			body.theme = body_t
			body.self_modulate = Color(1, 1, 1, 0.94)


func clear() -> void:
	if not _applied:
		return
	_applied = false
	_strip_mode = -1
	for id in _strip_saved:
		var entry = _strip_saved[id]
		if is_instance_valid(entry[0]):
			for prop in entry[1]:
				entry[0].set(prop, entry[1][prop])
	_strip_saved.clear()
	for item in _saved_sb:
		if is_instance_valid(item[0]):
			if item[2] == null:
				item[0].remove_stylebox_override(item[1])
			else:
				item[0].add_stylebox_override(item[1], item[2])
	_saved_sb.clear()
	for id in _saved:
		var entry = _saved[id]
		var node = entry[0]
		if is_instance_valid(node):
			for prop in entry[1]:
				node.set(prop, entry[1][prop])
	_saved.clear()
