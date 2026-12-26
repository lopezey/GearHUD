extends Node2D
const BG = preload("res://GearHUD/hud/SelectBanner.gdshader")
const Art = preload("res://GearHUD/Art.gd")
const Alt = preload("res://GearHUD/hud/SelectAlt.gd")
const Ultimax = preload("res://GearHUD/hud/SelectUltimax.gd")
const INK = Color("0b0c10")
const BONE = Color("f4f1e8")
const RED = Color("c4182a")
const P1_COLOR = Color("aca2ff")
const P2_COLOR = Color("ff7a81")
const GOLD = Color("ffd415")
const ICE = Color("9fe0ff")
const P1_WING = Color("221c38")
const P2_WING = Color("38141c")
const COUNT = 24
const CARD = 72
const GONE = Color(0.45, 0.46, 0.52, 0.65)
const HALF = CARD / 2
var css
var art
var search
var page = 0
var pages = 1
var cards = []
var _spots = []
var _cuts = {}
var _rounds = {}
var _shorts = {}
var _saved = {}
var _bounds = preload("res://GearHUD/hud/PortraitBounds.gd").new()
var strive = true
var _small
var _label
var _bare
var _large
var _banner_small
var _banner_large
var _arrows = []
var _tabs = []
const FILTERS = ["all","favorites","base","modded"]
const WIDTHS = [42,78,48,63]
var _last_search = ""
var _other = false
var _change = null
var _rules = preload("res://GearHUD/hud/MatchRules.gd").new()
var style = 0
var names = true
var slanted = false
var _alt = null
var _behind = null
var _sides = []
var _layout = []
var _popup_themes = []


func _box(bg, border = null, top = 1, left = 1, right = 1, bottom = 1, pad_x = 4, pad_y = 2):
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

func _popup_theme(accent, wing):
	var t = Theme.new()
	t.default_font = _small
	var panel = _box(INK, accent, 3, 1, 1, 1, 4, 4)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PopupMenu", panel)
	t.set_stylebox("hover", "PopupMenu", _box(wing, accent, 0, 3, 0, 0, 6, 2))
	t.set_color("font_color", "PopupMenu", BONE)
	t.set_color("font_color_hover", "PopupMenu", Color.white)
	t.set_color("font_color_disabled", "PopupMenu", Color("6e7280"))
	var btn_n = _box(Color("14161e"), Color("414552"), 1, 2, 1, 1, 6, 1)
	var btn_h = _box(wing, accent, 1, 3, 1, 1, 6, 1)
	var btn_p = _box(accent.darkened(0.25), Color.white, 1, 3, 1, 1, 6, 1)
	var btn_d = _box(Color("101218"), Color("282b34"), 1, 2, 1, 1, 6, 1)
	t.set_stylebox("normal", "Button", btn_n)
	t.set_stylebox("hover", "Button", btn_h)
	t.set_stylebox("focus", "Button", btn_h)
	t.set_stylebox("pressed", "Button", btn_p)
	t.set_stylebox("disabled", "Button", btn_d)
	t.set_color("font_color", "Button", BONE)
	t.set_color("font_color_hover", "Button", Color.white)
	t.set_color("font_color_focus", "Button", Color.white)
	t.set_color("font_color_pressed", "Button", Color.white)
	t.set_color("font_color_disabled", "Button", Color("6e7280"))
	t.set_stylebox("scroll", "VScrollBar", _box(INK, null, 0, 0, 0, 0, 2, 0))
	t.set_stylebox("grabber", "VScrollBar", _box(Color("414552"), null, 0, 0, 0, 0, 2, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(accent, null, 0, 0, 0, 0, 2, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", _box(accent, null, 0, 0, 0, 0, 2, 0))
	return t


func _font(size, outline = -1):
	var f = DynamicFont.new()
	f.font_data = preload("res://ui/PixeloidSans-Bold.ttf")
	f.size = size
	f.outline_size = (1 if size == 9 else 2) if outline < 0 else outline
	f.outline_color = INK
	return Art.small(strive, f)

func _save(n, key):
	if key in ["rect_position", "rect_size"]:
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			_save(n, side)
		return
	var nid = n.get_instance_id()
	if not _saved.has(nid):
		_saved[nid] = [n, {}]
	if not _saved[nid][1].has(key):
		_saved[nid][1][key] = n.get(key)

func _saved_get(n, key, fallback = null):
	var entry = _saved.get(n.get_instance_id())
	if entry != null and entry[1].has(key):
		return entry[1][key]
	return fallback

func _apply_value(n, key, value):
	_save(n, key)
	if n.get(key) != value:
		n.set(key, value)

func _fade(n):
	if is_instance_valid(n):
		_apply_value(n, "self_modulate", Color(1,1,1,0))

func _place(n, x, y, w, h):
	_save(n, "rect_position")
	_apply_value(n, "rect_size", Vector2(w,h))
	var pos = to_global(Vector2(x,y))
	if n.rect_global_position != pos:
		n.rect_global_position = pos

func setup(owner_css, sel_style = 0, strive_font = true):
	strive = strive_font
	style = sel_style
	css = owner_css
	art = css.get_node("SelectionArt")
	search = css.searchBar
	_other = css.has_method("_cc_build") and css.has_method("_visible_pick_name") and css.has_method("_cc_display_name")
	name = "GearSelect"
	css.add_child(self)
	if style > 0:
		css.move_child(self, css.game_settings_panel_container.get_index())
	else:
		css.move_child(self, css.scroll_container.get_index()+1)
	_small = preload("res://ui/default_font.tres")
	_label = Art.small(strive, _small)
	_bare = _label.duplicate()
	_bare.outline_size = 0
	_large = _font(18)
	_banner_small = _font(9, 0)
	_banner_large = _font(18, 0)
	_popup_themes = [_popup_theme(P1_COLOR, P1_WING), _popup_theme(P2_COLOR, P2_WING), _popup_theme(RED, Color("380f18"))]
	if style > 0:
		_alt = Ultimax.new() if style == 4 else Alt.new()
		if _alt.has_method("backdrop"):
			_behind = _alt.backdrop()
			css.add_child(_behind)
			css.move_child(_behind, art.get_index())
		_alt.setup(self, style)
	for i in [0,1]:
		var display = css.get_node("%%P%dDisplay" % (i+1))
		_apply_value(display.style_menu, "theme", _popup_themes[i])
		_apply_value(display.random_menu, "theme", _popup_themes[i])
		var s = "Left" if i == 0 else "Right"
		var offset = art.get_node(s+"Offset")
		var bg = offset.get_node("BackgroundPivot/Control/Background"+s)
		var mat = ShaderMaterial.new()
		mat.shader = BG
		var center = _alt.centers[i] if style > 0 else Vector2(36 if i == 0 else -36,-94)
		var local = offset.get_global_transform().xform(center)
		mat.set_shader_param("center", bg.get_global_transform().affine_inverse().xform(local))
		mat.set_shader_param("panel", bg.rect_size)
		_sides.append([display, offset.get_node("Character"+s), bg, mat, center, bg.get_parent().get_node("ColorRectEdge"), display.get_node("%PlayerLabel"), display.get_node("%CharacterLabel"), display.get_node("%CharacterPortrait")])
		var b = Button.new()
		add_child(b)
		b.rect_position = Vector2(278 if i==0 else 339, 310) if style > 0 else Vector2(243 if i==0 else 371,194)
		b.rect_size = Vector2(23,16) if style > 0 else Vector2(24,16)
		b.self_modulate.a = 0
		b.connect("pressed",self,"_step",[-1 if i==0 else 1])
		_arrows.append(b)
		if _other:
			_save(css._marks[i+1],"rect_position")
			_fade(css._hints[i+1])
	if not _other:
		_change = preload("res://GearHUD/hud/ChangePick.gd").new()
		_change.setup(self)
	if _other:
		var x = 198 if style > 0 else 135
		var tws = [40,74,46,60] if style > 0 else WIDTHS
		for j in range(4):
			var tab = Button.new()
			tab.rect_position = Vector2(x, 25) if style > 0 else Vector2(x+2,195)
			tab.rect_size = Vector2(tws[j]+2, 14 if style > 0 else 18)
			tab.self_modulate.a = 0
			tab.connect("pressed",self,"_filter_pick",[j])
			add_child(tab)
			_tabs.append(tab)
			x += tws[j] + (4 if style > 0 else 3)
		if style == 0:
			_arrows[0].rect_position = Vector2(395,196)
			_arrows[1].rect_position = Vector2(479,196)
	_fade(css.selecting_label)
	_apply_value(css.scroll_container,"follow_focus",false)
	_apply_value(css.scroll_container,"modulate",Color(1,1,1,0))
	if style == 1:
		_layout = [[css.quit_button,9,338,56,16,"QUIT"],[search.random_button,292,_alt.middle-28,56,56,""],
			[css.go_button,264,332,112,25,"GO"]]
	elif style == 2:
		_layout = [[css.quit_button,9,338,56,16,"QUIT"],[search.random_button,295,_alt.middle-25,50,50,""],
			[css.go_button,264,332,112,25,"GO"]]
	else:
		_layout = [[css.quit_button,9,338,56,16,"QUIT"],[search.random_button,147,338,81,16,"RANDOM"],
			[css.go_button,264,332,112,25,"GO"]]
	for entry in _layout:
		_fade(entry[0])
	_fade(search.options_button)
	_fade(search.clear_button)
	_fade(search.show_all_button)
	var le_theme = Theme.new()
	le_theme.default_font = _small
	var le_empty = StyleBoxEmpty.new()
	le_empty.content_margin_left = 5
	le_empty.content_margin_right = 4
	le_theme.set_stylebox("normal", "LineEdit", le_empty)
	le_theme.set_stylebox("focus", "LineEdit", le_empty)
	le_theme.set_stylebox("read_only", "LineEdit", le_empty)
	le_theme.set_color("font_color", "LineEdit", Color.white)
	le_theme.set_color("font_color_uneditable", "LineEdit", Color("8a8e9e"))
	le_theme.set_color("cursor_color", "LineEdit", RED)
	le_theme.set_color("selection_color", "LineEdit", Color("380f18"))
	_apply_value(search.line_edit, "theme", le_theme)
	_apply_value(search.options_panel, "theme", _popup_themes[2])
	var opt_bg = search.options_panel.get_node_or_null("Control/Panel")
	if opt_bg != null:
		_apply_value(opt_bg, "modulate", Color(1, 1, 1, 0.96))
		_apply_value(opt_bg, "margin_bottom", 4.0)
	var formats = css.game_settings_panel_container.get_node_or_null("%GameFormats")
	if formats != null:
		_apply_value(formats.get_popup(), "theme", _popup_themes[2])
	var cap = css.get_node_or_null("%TextureCapWarning")
	if cap != null:
		_apply_value(cap, "theme", _popup_themes[2])
		var bar = cap.get_node_or_null("VBoxContainer/TitleBar")
		if bar != null:
			var tbar = Theme.new()
			tbar.default_font = _small
			tbar.set_stylebox("panel", "Panel", _box(RED, null, 0, 0, 0, 0, 4, 1))
			_apply_value(bar, "theme", tbar)
		var body = cap.get_node_or_null("VBoxContainer/Contents")
		if body != null:
			var tbody = _popup_theme(RED, Color("380f18"))
			tbody.set_stylebox("panel", "PanelContainer", _box(INK, null, 0, 0, 0, 0, 8, 8))
			_apply_value(body, "theme", tbody)
	_rules.setup(css,self)
	for box in _roster_boxes():
		box.connect("sort_children",self,"_put_back")

func _roster_boxes():
	return [css.bttContainer,css.bttContainer.get_parent(),css.scroll_container] if css.bttContainer.get_parent() != css.scroll_container else [css.bttContainer,css.scroll_container]

func clear():
	if is_instance_valid(css):
		for box in _roster_boxes():
			if box.is_connected("sort_children",self,"_put_back"):
				box.disconnect("sort_children",self,"_put_back")
	if is_instance_valid(_behind):
		_behind.get_parent().remove_child(_behind)
		_behind.queue_free()
	if is_instance_valid(_rules):
		_rules.clear()
	for id in _saved:
		var entry = _saved[id]
		var n = entry[0]
		if is_instance_valid(n):
			for key in entry[1]:
				n.set(key, entry[1][key])
	_saved.clear()
	if is_instance_valid(css):
		css.bttContainer.queue_sort()
		css.h_box_container.queue_sort()
		for side in _sides:
			if is_instance_valid(side[0]):
				side[0].queue_sort()
		if _other:
			css._apply_layout()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()

func _filter_pick(index):
	if css._filter != FILTERS[index]:
		css._filter = FILTERS[index]
		css._cc_show_filter_name()
		css.scroll_container.scroll_vertical = 0
		css._cc_save_state()
	page = 0

func _step(direction):
	page = int(clamp(page + direction, 0, pages-1))

func hint(i):
	return css._hints[i+1].visible if _other else _change.hint(i+1)

func _popup_open():
	var cap_dim = css.get_node_or_null("%TextureCapDim")
	if search.options_panel.visible or (cap_dim != null and cap_dim.visible):
		return true
	var codex_layer = css.get("__tri_char_codex__options_layer")
	if is_instance_valid(codex_layer) and codex_layer.visible:
		return true
	for data in _sides:
		if data[0].style_menu.visible or data[0].random_menu.visible:
			return true
	return false

func _input(event):
	if event is InputEventMouseButton and event.pressed and is_visible_in_tree():
		var hit_rect = _alt.wheel_at if style > 0 else Rect2(12,217,616,112)
		if not hit_rect.has_point(to_local(event.position)):
			return
		if style > 0 and not _rules.compact:
			return
		if _popup_open():
			return
		if event.button_index in [BUTTON_WHEEL_UP,BUTTON_WHEEL_DOWN]:
			_step(1 if event.button_index == BUTTON_WHEEL_DOWN else -1)
			get_tree().set_input_as_handled()

func _remember(book: Dictionary, key: int, value):
	if book.size() > 500:
		book.clear()
	book[key] = value
	return value

func draw_face(tex, shape: PoolVector2Array, mid: Vector2, tint: Color) -> void:
	var key = hash([tex.get_instance_id(),tex.get_size(),tex.region if tex is AtlasTexture else null,shape,mid])
	_draw_cut(_cuts[key] if _cuts.has(key) else _remember(_cuts,key,_cut(tex,shape,mid,1.0)),tint)

func _draw_cut(cut: Array, tint: Color) -> void:
	var tints = PoolColorArray([tint])
	for piece in cut[1]:
		draw_polygon(piece[0],tints,piece[1],cut[0])

func _cut(tex, shape: PoolVector2Array, mid: Vector2, by: float) -> Array:
	var pieces = []
	var size = tex.get_size()*by
	var at = (mid-size*0.5).round()
	var shift = Vector2.ZERO
	var full = tex.get_size()
	if tex is AtlasTexture and tex.atlas != null:
		shift = tex.region.position-tex.margin.position
		full = tex.atlas.get_size()
		size = tex.region.size*by
		at += tex.margin.position*by
		shift += tex.margin.position
		tex = tex.atlas
	for piece in Geometry.intersect_polygons_2d(shape,
			PoolVector2Array([at,at+Vector2(size.x,0),at+size,at+Vector2(0,size.y)])):
		var uv = PoolVector2Array()
		for p in piece:
			uv.append(((p-at)/by+shift)/full)
		pieces.append([piece,uv])
	return [tex,pieces]

func _draw_fitted(tex, shape: PoolVector2Array, tint: Color) -> void:
	var key = hash([tex.get_instance_id(),shape,names])
	_draw_cut(_cuts[key] if _cuts.has(key) else _remember(_cuts,key,_fit_card(tex,shape)),tint)

func _fit_card(tex, shape: PoolVector2Array) -> Array:
	var box = Rect2(shape[0],Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	var width = ceil(box.size.x)
	var plain = _bounds.face(tex,width)
	if plain != null:
		tex = plain
	var used = _region(tex) if plain == null else Rect2(Vector2.ZERO,plain.get_size())
	var by = _bounds.scale(tex,used,width,1.0)
	var size = used.size*by
	var spare = box.size.y-size.y
	var scene = used.size.x > width*0.9 and used.size.x > used.size.y*1.1 and (plain == null or _bounds.head(plain) == null)
	var drop = spare*0.5 if spare > 0.0 else spare*(0.4 if size.y > box.size.y*3.0 else 0.25) if scene else 0.0
	var at = Vector2(box.position.x+(box.size.x-size.x)*0.5,box.position.y+drop).round()
	if plain != null and used.size.x < width*0.75:
		var lean = clamp(used.size.x*0.5-_bounds.middle(plain),-8.0,8.0)
		at.x = round(at.x+lean)
	elif plain != null and size.x > width and _bounds.head(plain) != null:
		at.x = round(box.position.x+box.size.x*0.5-_bounds.head(plain).x*by)
	if plain != null:
		at = _bounds.to_heart(plain,_to_head(plain,at,size,box.grow_individual(0,0,0,-10) if names else box,by),size,box,by)
	return _cut(tex,shape,at+(tex.get_size()*0.5-used.position)*by,by)

func _to_head(plain, at: Vector2, size: Vector2, view: Rect2, by: float) -> Vector2:
	var head = _bounds.head(plain)
	if head != null:
		if at.y+(head.y+(22.0 if head.y >= 10.0 else 16.0))*by > view.end.y:
			at.y = round(max(view.position.y+2.0-head.y*by,view.end.y-size.y))
		if abs(at.x+head.x*by-view.position.x-view.size.x*0.5) > view.size.x*0.3:
			at.x = round(view.position.x+view.size.x*0.5-head.x*by)
	return at

func draw_head(tex, shape: PoolVector2Array, view: Rect2, tint: Color, near := 1.0) -> void:
	var key = hash([tex.get_instance_id(),shape,view,near])
	_draw_cut(_cuts[key] if _cuts.has(key) else _remember(_cuts,key,_fit_head(tex,shape,view,near)),tint)

func _fit_head(tex, shape: PoolVector2Array, view: Rect2, near: float) -> Array:
	var width = ceil(view.size.x*1.35)
	var plain = _bounds.face(tex,width)
	if plain != null:
		tex = plain
	var used = _region(tex) if plain == null else Rect2(Vector2.ZERO,plain.get_size())
	var by = _bounds.scale(tex,used,width,near)
	var size = used.size*by
	var spare = view.size.y-size.y
	var wide = used.size.x*by > view.size.x*1.2 and used.size.x > used.size.y*1.1
	var middle = size.x*0.5
	if plain != null and not wide:
		middle = _bounds.middle(plain)*by
	elif plain != null and _bounds.head(plain) != null:
		middle = _bounds.head(plain).x*by
	var drop = 0.0
	if spare > 0.0:
		drop = spare*0.5
	elif wide and (plain == null or _bounds.head(plain) == null):
		drop = spare*(0.4 if size.y > view.size.y*3.0 else 0.25)
	var at = Vector2(view.position.x+view.size.x*0.5-middle,view.position.y+drop).round()
	if plain != null:
		at = _bounds.to_heart(plain,_to_head(plain,at,size,view,by),size,view,by)
	return _cut(tex,shape,at+(tex.get_size()*0.5-used.position)*by,by)

func _region(tex):
	return _bounds.region(tex)

func _side(i):
	var data = _sides[i]
	var d = data[0]
	var banner = data[1]
	var bg = data[2]
	if bg.texture == art.default_background:
		_apply_value(bg,"stretch_mode",TextureRect.STRETCH_SCALE)
		_apply_value(bg,"material",data[3])
		_apply_value(bg,"modulate",P1_WING if i == 0 else P2_WING)
		_apply_value(data[5],"color",P1_COLOR if i == 0 else P2_COLOR)
	elif _saved.has(bg.get_instance_id()):
		bg.material = _saved_get(bg, "material", bg.material)
		bg.stretch_mode = _saved_get(bg, "stretch_mode", bg.stretch_mode)
	if _behind != null:
		_behind.position.x = position.x
		_fade(bg)
		_fade(data[5])
		var plain = bg.get_parent().get_node_or_null("ColorRect")
		if plain != null:
			_fade(plain)
	if banner.texture != null:
		var size = banner.texture.get_size()
		var r = Rect2(Vector2.ZERO, size) if banner.texture is AnimatedTexture else _region(banner.texture)
		var max_h = _alt.art_size.y if style > 0 else 160.0
		var max_w = _alt.art_size.x if style > 0 else 198.0
		var scale_by = min(max_h/max(1,r.size.y),max_w/max(1,r.size.x))
		var mid = r.position + r.size/2
		if banner.flip_h:
			mid.x = size.x-mid.x
		_save(banner,"rect_position")
		_apply_value(banner,"rect_size",size)
		_apply_value(banner,"rect_scale",Vector2.ONE*scale_by)
		var target_pos = data[4]
		banner.rect_position = (target_pos-mid*scale_by).round()
	_fade(data[6])
	var label = data[7]
	if label.align != Label.ALIGN_LEFT:
		_fade(label)
	elif _saved.has(label.get_instance_id()):
		label.self_modulate = _saved_get(label, "self_modulate", label.self_modulate)
	var portrait = data[8]
	if not _other:
		var hide_banner = portrait.is_visible_in_tree() and portrait.texture != null and portrait.modulate.a > 0.25
		_save(banner, "modulate")
		banner.modulate.a = 0.0 if hide_banner else 1.0
		_save(portrait, "self_modulate")
		portrait.self_modulate.a = 0.0 if _change.empty(i+1) else _saved_get(portrait, "self_modulate").a
	if _behind != null:
		_behind.follow(i,banner)
	_place(portrait,_alt.portraits_at[i].x,_alt.portraits_at[i].y,64,64) if style > 0 else _place(portrait,74 if i==0 else 502,54,64,64)
	var sx = _alt.buttons_at[i].x if style > 0 else (19 if i==0 else (531 if _other else 485))
	var sy = _alt.buttons_at[i].y if style > 0 else 199
	var sw = 58 if style > 0 else 66
	var rx = sx + (62 if style > 0 else 71)
	_place(d.style_buttons,sx,sy,92,16)
	_place(d.style_menu_button,sx,sy,sw,16)
	_place(d.random_menu_button,rx,sy,19,16)
	_fade(d.style_menu_button)
	_fade(d.random_menu_button)
	for menu in [d.style_menu, d.random_menu]:
		if menu.visible:
			_apply_value(menu, "theme", _popup_themes[i])
			var items = menu.get_child(0).get_child(0) if menu.get_child_count() > 0 and menu.get_child(0).get_child_count() > 0 else null
			if style > 0 and items != null and d.has_method("_menu_width") and d.has_method("_menu_item_height"):
				_fit_menu(d, menu, items, d.style_menu_button)
			else:
				var ms = menu.rect_size
				var mgp = menu.rect_global_position
				var nx = clamp(mgp.x, 4.0, max(4.0, get_viewport_rect().size.x - 4.0 - ms.x))
				var ny = clamp(mgp.y, 24.0, max(24.0, 334.0 - ms.y))
				if abs(nx - mgp.x) > 0.5 or abs(ny - mgp.y) > 0.5:
					menu.rect_global_position = Vector2(round(nx), round(ny))
			if items != null:
				var accent = side_tint(i)
				var wing = P1_WING if i == 0 else P2_WING
				for btn in items.get_children():
					if btn is Button and btn.has_color_override("font_color") and not btn.has_stylebox_override("normal"):
						btn.add_color_override("font_color", Color.white)
						btn.add_stylebox_override("normal", _box(wing, accent, 1, 3, 1, 1, 6, 1))

func _fit_menu(d, menu, items, button):
	var h = d._menu_item_height()
	var count = items.get_child_count()
	var tall = count * (h + 2.0)
	var frame = menu.get_stylebox("panel").get_minimum_size().y
	var top = button.rect_global_position.y - 2.0
	var foot = button.rect_global_position.y + 18.0
	var below = 334.0 - foot
	var above = top - 24.0
	var down = tall + frame <= below or below >= above
	var width = d._menu_width(items, get_viewport_rect().size)
	var shown = min(tall, (below if down else above) - frame)
	var line = width - (16.0 if tall > shown else 6.0)
	var scroll = items.get_parent()
	if scroll.rect_min_size != Vector2(width - 2.0, shown) or items.rect_min_size != Vector2(line, tall):
		scroll.rect_min_size = Vector2(width - 2.0, shown)
		items.rect_min_size = Vector2(line, tall)
	for i in range(count):
		var item = items.get_child(i)
		if item.rect_size != Vector2(line, h):
			item.rect_size = Vector2(line, h)
		if item.rect_position != Vector2(2.0, i * (h + 2.0)):
			item.rect_position = Vector2(2.0, i * (h + 2.0))
	var size = menu.get_combined_minimum_size()
	if menu.rect_size != size:
		menu.rect_size = size
	var at = Vector2(clamp(round(button.rect_global_position.x + 40.0 - size.x * 0.5), 4.0, max(4.0, get_viewport_rect().size.x - 4.0 - size.x)),
		foot if down else top - size.y)
	if menu.rect_global_position != at:
		menu.rect_global_position = at

func _put_back():
	for spot in _spots:
		var b = spot[0]
		if is_instance_valid(b):
			b.rect_scale = spot[1] / b.rect_size
			b.rect_global_position = spot[2]

func spot(b, size, at):
	_spots.append([b, size, at])

func refresh():
	if not _other:
		_change.refresh(_popup_open())
	position.x = round(max(0.0, (css.rect_size.x - 640.0) * 0.5))
	_rules.position.x = position.x
	_rules.refresh(self)
	for i in [0,1]:
		_side(i)
	for e in _layout:
		_place(e[0],e[1],e[2],e[3],e[4])
	var box = search.options_button.get_parent()
	_place(box,71,354-box.rect_size.y,70,box.rect_size.y)
	_place(search.options_button,71,338,70,16)
	var narrow = search.line_edit.text != ""
	_place(search.line_edit,414,338,108 if narrow else 210,16)
	_place(search.clear_button,526,338,41,16)
	_place(search.show_all_button,571,338,60,16)
	if _other:
		for side in [1,2]:
			css._marks[side].rect_position = Vector2(-1200,-1200)
		if style > 0:
			for side in [1,2]:
				var area = _alt.picks_at[side-1]
				_place(css._sides[side],area.position.x,area.position.y,area.size.x,area.size.y)
		_place(css._filter_btn,-300,194,61,16)
		_place(css._empty_label,215,255,210,26)
	if css.chat_button.visible:
		_place(css.chat_button,5,145,62,24)
	_fade(css.loadingLabel)
	_place(css.importWarningLabel,4,305,632,12)
	_roster()
	update()

func _roster():
	var scroll = css.scroll_container
	_place(scroll,0,217,640,113)
	var entries = []
	for b in css.bttContainer.get_children():
		if b is Button and b.visible:
			entries.append(b)
	if _last_search != search.line_edit.text:
		page = 0
		_last_search = search.line_edit.text
	var per_page = _alt.slots.size() if (style > 0 and _alt != null) else COUNT
	pages = max(1,int(ceil(entries.size()/float(per_page))))
	page = min(page,pages-1)
	_arrows[0].disabled = page == 0
	_arrows[1].disabled = page+1 == pages
	cards.clear()
	_spots.clear()
	if style > 0 and _alt != null:
		_alt.place_roster(self, entries)
		return
	var total = min(COUNT,entries.size()-page*COUNT)
	for idx in range(entries.size()):
		var b = entries[idx]
		var j = idx-page*COUNT
		if j<0 or j>=COUNT:
			_apply_value(b,"rect_position",Vector2(-2000,-2000))
			spot(b,b.rect_size,Vector2(-2000,-2000))
			continue
		var row = j/8
		var cols = min(8,total-row*8)
		var x = 320+(j%8)*(CARD+4)-(cols-1)*(HALF+2)+int((min(3,ceil(total/8.0))-1-2*row)*6)
		var y = 220+row*37
		_save(b,"rect_position")
		_apply_value(b,"rect_scale",Vector2(CARD,34)/b.rect_size)
		b.rect_global_position = to_global(Vector2(x-HALF,y))
		spot(b,Vector2(CARD,34),b.rect_global_position)
		cards.append([b,x,y])

func side_tint(i):
	return P1_COLOR if int(clamp(i,0,1)) == 0 else P2_COLOR

func _hint_tab(left,col):
	var d = 1 if left else -1
	var hx = 18 if left else 510
	_bar(hx,156,112,16,6*d,col)
	_bar(hx+2,158,108,14,5*d,INK)
	_text("CLICK TO CHANGE",hx+56+3*d,165,104,Color.white,false,true)

func _banner_wordmark(tex,cx,cy):
	var r = _region(tex)
	var sc = min(132.0/max(1.0,r.size.x),20.0/max(1.0,r.size.y))
	var sz = (r.size*sc).round()
	var pos = (Vector2(cx,cy)-sz/2).round()
	draw_texture_rect_region(tex,Rect2(pos+Vector2(1,1),sz),r,Color(0,0,0,0.55))
	draw_texture_rect_region(tex,Rect2(pos,sz),r,Color.white)

func _edge_label(t,x,y,rot,color):
	_text_at(t,Vector2(x,y),rot,0,0,0,color,false)

func _bar(x,y,w,h,k,c):
	draw_colored_polygon(PoolVector2Array([Vector2(x+k,y),Vector2(x+w+k,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)

func _round(x,y,w,h,r) -> PoolVector2Array:
	var key = hash([w,h,r])
	if _rounds.has(key):
		return Transform2D(0.0,Vector2(x,y)).xform(_rounds[key])
	var out = PoolVector2Array()
	var mids = [Vector2(w-r,h-r),Vector2(r,h-r),Vector2(r,r),Vector2(w-r,r)]
	for i in range(4):
		for n in range(9):
			out.append(mids[i]+Vector2(r,0).rotated((i+n/8.0)*PI*0.5))
	_remember(_rounds,key,out)
	return Transform2D(0.0,Vector2(x,y)).xform(out)

func _text_at(t,origin,rot,x,y,limit=0,color=BONE,big=false,flat=false,font=null):
	if font == null:
		font = (_banner_large if big else _banner_small) if flat else (_large if big else _label)
	var width = font.get_string_size(t).x
	var factor = min(1.0,limit/max(1.0,width)) if limit>0 else 1.0
	var local = Vector2(round(x-width*factor/2),round(y+font.get_ascent()-font.get_height()/2))
	var xform = Transform2D(rot,origin) * Transform2D(0.0,local) * Transform2D().scaled(Vector2(factor,1.0))
	draw_set_transform_matrix(xform)
	draw_string(font,Vector2.ZERO,t,color)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _text(t,x,y,limit=0,color=BONE,big=false,flat=false,font=null):
	_text_at(t,Vector2.ZERO,0.0,x,y,limit,color,big,flat,font)

func draw_name(text, x, y, room, color, font = null):
	if font == null:
		font = _label
	var key = hash([text,room,font.get_instance_id()])
	_text(_shorts[key] if _shorts.has(key) else _remember(_shorts,key,_shorten(text,room,font)),x,y,0,color,false,false,font)

func _shorten(text, room, font) -> String:
	text = text.strip_edges()
	var short = text.split("(")[0].strip_edges()
	var word = short.split(" ")[0]
	for t in [text,short,word]:
		if t != "" and font.get_string_size(t).x <= room:
			return t
	if word == "":
		word = text
	while word.length() > 1 and font.get_string_size(word).x > room:
		word = word.left(word.length()-1)
	return word

func _card_name(text, x, y, room, color):
	var key = hash([text,room])
	var best = _shorts[key] if _shorts.has(key) else _remember(_shorts,key,_two_lines(text,room))
	if best.empty():
		draw_name(text,x,y,room,color,_bare)
		return
	for k in [0,1]:
		_text(best[0][k],x,y-6+k*11,0,color,false,false,_bare)

func _two_lines(text, room) -> Array:
	text = text.strip_edges()
	var words = Array(text.split(" ",false))
	var best = null
	if _bare.get_string_size(text).x > room:
		for i in range(1,words.size()):
			var lines = [PoolStringArray(words.slice(0,i-1)).join(" "),PoolStringArray(words.slice(i,words.size()-1)).join(" ")]
			var wide = max(_bare.get_string_size(lines[0]).x,_bare.get_string_size(lines[1]).x)
			if wide <= room and (best == null or wide < best[1]):
				best = [lines,wide]
	return best if best != null else []

func banner_name(text, x, y, limit, color, big := true, flat := true):
	if big and _banner_large.get_string_size(text).x*0.8 > limit:
		big = false
	_text(text,x,y,limit,color,big,flat)

func _button(b,x,y,w,t):
	if not b.is_visible_in_tree():
		return
	var hot = not b.disabled and (b.is_hovered() or b.has_focus())
	var edge = side_tint(css.current_player-1) if hot else Color("414552")
	if b == css.go_button:
		_bar(264,332,104,25,8,Color("482131") if b.disabled else RED)
		for xx in [258,371]:
			_bar(xx,332,3,25,8,edge if b.disabled else GOLD)
		_text(t,320,344,98,GOLD if hot else BONE,true)
	else:
		_bar(x,y,w,16,5,edge)
		_bar(x+1,y+1,w-2,14,5,Color("14161e"))
		_text(t,x+w/2+2,y+8,w-2,side_tint(css.current_player-1) if hot else BONE)

func _draw_codex_prompt(prompt,x,y):
	var opt_btn = prompt.get_node_or_null("OptionsButton")
	var play_btn = prompt.get_node_or_null("PlayButton")
	var active_col = side_tint(css.current_player-1)
	var active_wing = P1_WING if css.current_player == 1 else P2_WING
	if slanted:
		_bar(x-HALF-1,y,CARD,34,3,active_col)
		_bar(x-HALF,y+1,CARD-2,32,3,INK)
	else:
		draw_colored_polygon(_round(x-HALF,y,CARD,34,11),active_col)
		draw_colored_polygon(_round(x-HALF+1,y+1,CARD-2,32,10),INK)
	var opt_dis = opt_btn != null and opt_btn.disabled
	var opt_hot = opt_btn != null and not opt_dis and (opt_btn.is_hovered() or opt_btn.has_focus())
	_bar(x-HALF+1,y+2,CARD-4,14,2,active_col if opt_hot else (Color("282b34") if opt_dis else Color("414552")))
	_bar(x-HALF+2,y+3,CARD-6,12,2,active_wing if opt_hot else Color("14161e"))
	_text("OPTIONS",x,y+9,CARD-8,Color("6e7280") if opt_dis else (Color.white if opt_hot else ICE))
	var play_hot = play_btn != null and (play_btn.is_hovered() or play_btn.has_focus())
	_bar(x-HALF+1,y+18,CARD-4,14,2,Color("5eff8f") if play_hot else Color("28c85a"))
	_bar(x-HALF+2,y+19,CARD-6,12,2,Color("1c4a2b") if play_hot else Color("102418"))
	_text("PLAY!",x,y+25,CARD-8,Color.white if play_hot else Color("5eff8f"))

func missing(b) -> bool:
	return css.has_method("_char_is_available_cached") and not css._char_is_available_cached(b.name)

func _card(b,x,y,picks):
	var tag = ""
	for i in [0,1]:
		if picks[i] == b.name:
			tag += str(i+1)
	var gone = tag == "" and missing(b)
	var hot = not gone and (b.is_hovered() or b.has_focus())
	var c = side_tint(css.current_player-1) if hot else Color("23252b" if gone else "535862")
	var bg = Color("101116" if gone else "22262e")
	if tag!="":
		c = side_tint(0 if tag.begins_with("1") else 1)
		bg = c.darkened(0.65)
	var k = 2 if hot or tag!="" else 1
	var face
	if slanted:
		_bar(x-HALF-1,y,CARD,34,3,c)
		_bar(x-HALF-1+k,y+k,CARD-2*k,34-2*k,3,bg)
		var left = x-HALF-1+k
		var right = left+CARD-2*k
		var top = 3.0*(1.0-k/34.0)
		var low = 24 if names else 34-k
		var foot = 3.0*(1.0-low/34.0)
		face = PoolVector2Array([Vector2(left+top,y+k),Vector2(right+top,y+k),Vector2(right+foot,y+low),Vector2(left+foot,y+low)])
	else:
		draw_colored_polygon(_round(x-HALF,y,CARD,34,11),c)
		face = _round(x-HALF+k,y+k,CARD-2*k,34-2*k,11-k)
		draw_colored_polygon(face,bg)
	var figure = b.get_node_or_null("CCFigureClip/Figure") if _other else null
	var icon = figure if figure != null else b.get_node_or_null("ClipContents/TextureRect")
	if icon != null and icon.texture != null:
		var tint = (GONE if gone else Color.white) if slanted else Color(1,1,1,0.04 if gone else 0.5 if hot or tag != "" else 0.24)
		tint.a *= b.modulate.a * (figure.self_modulate.a if figure != null else 1.0)
		if slanted:
			_draw_fitted(icon.texture,face,tint)
		else:
			draw_face(icon.texture,face,Vector2(x-HALF+8,y+25),tint)
	var dim = b.modulate.a < 0.5 or (b.disabled and css.go_button.disabled and tag=="")
	if names:
		var ink = Color("5a5d68") if gone else Color("9797a0") if dim else (side_tint(css.current_player-1) if hot else BONE)
		if slanted:
			_bar(x-HALF,y+24,CARD-2,10,1,INK)
			draw_name(b.text,x,y+29,CARD+1,ink)
		else:
			_card_name(b.text,x,y+17,CARD-2,ink)
	var prompt = b.get_node_or_null("CharSelectOptionsPrompt")
	if prompt != null and prompt.visible:
		_draw_codex_prompt(prompt,x,y)
		return
	var star = b.get_node_or_null("CCStar") if _other else null
	if star != null and star.visible:
		_bar(x+HALF-16,y,14,12,3,INK)
		draw_set_transform(Vector2(x+HALF-13,y+1),0,Vector2.ONE)
		for part in star.get_children():
			if part is Polygon2D:draw_colored_polygon(part.polygon,part.color)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if tag!="":
		for ch in tag:
			var p1_tag = ch == "1"
			var tc = P1_COLOR if p1_tag else P2_COLOR
			var bx = x - HALF - 2 if p1_tag else x + HALF - 13
			var by = y - 3 if p1_tag else y + (14 if slanted else 26)
			_bar(bx,by,13,11,2,tc)
			_text(ch,bx+7,by+5,12,BONE)

func _draw():
	if not is_instance_valid(css) or _sides.size()!=2:
		return
	var picks = ["",""]
	var showns = ["",""]
	var wms = [null,null]
	for i in [0,1]:
		var display = _sides[i][0]
		var label = _sides[i][7]
		var shown = label.text if display.is_visible_in_tree() and _sides[i][8].is_visible_in_tree() else ""
		var pick = css.selected_characters.get(i+1)
		var wm = null
		if _other:
			picks[i] = css._visible_pick_name(i+1)
			var picked = css._pick_button(i+1)
			if is_instance_valid(picked):
				shown = css._cc_display_name(picked)
				if css.has_method("_cc_wordmark"):
					wm = css._cc_wordmark(picked)
			elif not css.singleplayer and i+1!=css.current_player:
				shown = ""
			elif i+1 == css.current_player and css.has_method("_cc_wordmark"):
				for card in cards:
					if is_instance_valid(card[0]) and (card[0].is_hovered() or card[0].has_focus()):
						wm = css._cc_wordmark(card[0])
						break
		elif pick != null and shown!="":
			picks[i] = pick.get("name","")
		elif _change.empty(i+1):
			shown = ""
		showns[i] = shown
		wms[i] = wm
	if style > 0 and _alt != null:
		_alt.draw_screen(self, picks, showns, wms)
		_rules.captions(self)
		for e in _layout:
			if e[5] != "":
				_button(e[0],e[1],e[2],e[3],e[5])
		_button(search.options_button,71,338,70,"OPTIONS")
		if search.line_edit.is_visible_in_tree():
			var narrow = search.line_edit.text != ""
			var sw = 112 if narrow else 216
			var focused = search.line_edit.has_focus()
			var edge = side_tint(css.current_player-1) if focused else Color("414552")
			_bar(408,338,sw,16,5,edge)
			_bar(409,339,sw-2,14,5,Color("14161e"))
			_bar(408,338,4,16,5,side_tint(css.current_player-1))
			if narrow:
				_button(search.clear_button,526,338,41,"CLEAR")
				var all_on = search.show_all_button.pressed
				var all_edge = side_tint(css.current_player-1) if (all_on or search.show_all_button.is_hovered()) else Color("414552")
				_bar(571,338,60,16,5,all_edge)
				_bar(572,339,58,14,5,P1_WING if all_on else Color("14161e"))
				_text("ALL",603,346,56,Color.white if all_on else BONE)
		return
	_edge_label("PLAYER 1  //  VERSUS",8,92,-PI*0.5,Color(1,1,1,0.35))
	_edge_label("PLAYER 2  //  VERSUS",632,92,PI*0.5,Color(1,1,1,0.35))
	for i in [0,1]:
		var display = _sides[i][0]
		var shown = showns[i]
		var wm = wms[i]
		var left = i==0
		var d = 1 if left else -1
		var col = side_tint(i)
		var wing = P1_WING if left else P2_WING
		_bar(0 if left else 454,172,186,24,9*d,wing)
		_text("P"+str(i+1),16 if left else 624,184,0,Color.white,false,true)
		if wm != null and wm[0] != null:
			_banner_wordmark(wm[0],96 if left else 544,184)
		else:
			banner_name(shown.to_upper(),96 if left else 544,184,128,Color.white)
		if hint(i):
			_hint_tab(left,col)
		var x = 19 if left else (531 if _other else 485)
		_button(display.style_menu_button,x,199,65,"STYLES")
		_button(display.random_menu_button,x+71,199,18,"?")
	_rules.captions(self)
	if _other:
		var ready=css.singleplayer and css._both_picked()
		var status="READY TO FIGHT" if ready else css.selecting_label.text
		var accent=BONE if ready else side_tint(css.current_player-1)
		if css.loadingLabel.visible and css.loadingLabel.percent_visible>0 and css.loadingLabel.text!="":
			status=css.loadingLabel.text
		_bar(211,170,213,17,5,INK)
		for j in [0,1]:
			_bar(208+j*219,170,3,17,5,side_tint(j))
		_text(status,320,178,200,accent)
		var x=135
		for j in range(4):
			var active=css._filter==FILTERS[j]
			var w=WIDTHS[j]
			_bar(x,195,w,18,6,RED if active else (BONE if _tabs[j].is_hovered() or _tabs[j].has_focus() else Color("424553")))
			if not active:_bar(x+1,196,w-2,16,6,Color("161820"))
			_text(["ALL","FAVORITES","BASE","MODDED"][j],x+w/2+3,204)
			x+=w+3
		_button(_arrows[0],395,196,21,"<")
		_button(_arrows[1],479,196,21,">")
		_bar(420,196,58,16,4,INK)
		_text("%d / %d" % [page+1,pages],449,204,55)
	else:
		if css.selecting_label.visible:
			_bar(219,170,197,18,5,INK)
			if css.singleplayer and _change.picked(1) and _change.picked(2):
				_text("READY TO FIGHT",320,179,192,BONE)
			else:
				_text(css.selecting_label.text,320,179,192,side_tint(css.current_player-1))
		_button(_arrows[0],244,194,18,"<")
		_button(_arrows[1],371,194,18,">")
		if css.loadingLabel.visible and css.loadingLabel.percent_visible>0 and css.loadingLabel.text!="":
			_text(css.loadingLabel.text,320,202,100,BONE)
		else:
			_text("%d / %d" % [page+1,pages],320,202,90,BONE)
	for card in cards:
		if is_instance_valid(card[0]):
			_card(card[0],card[1],card[2],picks)
	for e in _layout:
		_button(e[0],e[1],e[2],e[3],e[5])
	_button(search.options_button,71,338,70,"OPTIONS")
	if search.line_edit.is_visible_in_tree():
		var narrow = search.line_edit.text != ""
		var sw = 112 if narrow else 216
		var focused = search.line_edit.has_focus()
		var edge = side_tint(css.current_player-1) if focused else Color("414552")
		_bar(408,338,sw,16,5,edge)
		_bar(409,339,sw-2,14,5,Color("14161e"))
		_bar(408,338,4,16,5,side_tint(css.current_player-1))
		if narrow:
			_button(search.clear_button,526,338,41,"CLEAR")
			var all_on = search.show_all_button.pressed
			var all_edge = side_tint(css.current_player-1) if (all_on or search.show_all_button.is_hovered()) else Color("414552")
			_bar(571,338,60,16,5,all_edge)
			_bar(572,339,58,14,5,P1_WING if all_on else Color("14161e"))
			_text("ALL",603,346,56,Color.white if all_on else BONE)
