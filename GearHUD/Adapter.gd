extends Node
# The only file that reads the match. It turns it into a plain dictionary for Hud.gd
# and tidies the vanilla HUD out of the way. It never changes the match itself.

const SelectSkin = preload("res://GearHUD/hud/CharacterSelect.gd")
var _select_skin = null
const TurnInfo = preload("res://GearHUD/hud/TurnInfo.gd")
const RoundStart = preload("res://GearHUD/RoundStart.gd")
const MenuSkin = preload("res://GearHUD/hud/MenuSkin.gd")
const HUD = preload("res://GearHUD/hud/Hud.tscn")

# Vanilla pieces this HUD replaces, per player (%d). Faded instead of hidden, because
# the game keeps updating them and reads their visibility.
const REPLACED = [
	"%%P%dHealthBar", "%%P%dBurstMeter", "%%P%dUsername", "%%P%dAirMovementLabel", "%%P%dComboCounter",
	"%%P%dFeintDisplay", "%%P%dCounterLabel", "%%P%dSuperContainer", "%%ActiveP%dSuperContainer", "%%ActiveP%dNumSupers",
]
# These two carry labels that are still needed, so only their own text is faded.
const CANCEL_TEXT = {1: "HudLayer/HudLayer/FeintDisplay/Label", 2: "HudLayer/HudLayer/FeintDisplay/Label2"}
# What a health bar looks like when no fighter has touched it.
const PLAIN_FRAME = {1: preload("res://ui/healthbar2.png"), 2: preload("res://ui/healthbar_p2_2.png")}
const PLAIN_PARTS = ["HealthBarTrail", "GhostHealthBar", "HpCount"]
# Vanilla labels that stay, moved out from under the new pieces.
const MOVED = {
	"%AdvantageLabel": Vector2(0, -7), "%BlockAdvantageLabel": Vector2(0, -7),
	"%NeutralLabel": Vector2(0, 42),
	"%P1AdvantageLabel": Vector2(60, 44), "%P1SadnessLabel": Vector2(60, 44), "%P1BraceLabel": Vector2(60, 44), "%P1GuardBreakLabel": Vector2(60, 44),
	"%P2AdvantageLabel": Vector2(-60, 44), "%P2SadnessLabel": Vector2(-60, 44), "%P2BraceLabel": Vector2(-60, 44), "%P2GuardBreakLabel": Vector2(-60, 44),
}
# The DI wheel and per-fighter toggles hang into the slot the super bars use.
const WHEELS = "TopRow/Panel/TopRowDataContainer"
const WHEEL_LIFT = Vector2(0, -9)
const LAST_MOVE_Y = 80.0

var enabled = true setget set_enabled
var main = null

var _hud = null
var _hud_font = null
var _hud_layer = null
var _fades = {}
var _applied = false
var _custom = {1: false, 2: false}  # sides left to a fighter that brings its own HUD
var _needs_snap = true
var _game = null
var _tick = -1
var _last_move = {}
var _mod_options = null
var _opt_page = null
var _replays = null
var _global = null
var _nodes = {}
var _hud_check = 0
var _restore_fighter_hud = false
var _portraits = {}
var _portrait_modes = {}
var _portrait_sizes = {}
var _menus = MenuSkin.new()
var _info = TurnInfo.new()
var _intro = null
var _intro_hold = false
var _intro_for = null
var _pending_start = false
var _last_alpha = {}


func start(new_main) -> void:
	main = new_main
	_replays = get_node("/root/ReplayManager")
	_global = get_node("/root/Global")
	_opt_page = null
	_nodes = {
		"hp1": main.get_node("%P1HealthBar"),
		"opt_bar": main.get_node("%OptionsBarContainer"),
		"adv": main.get_node("%AdvantageLabel"),
		"badv": main.get_node("%BlockAdvantageLabel"),
		"u1": main.get_node("%P1Username"),
		"u2": main.get_node("%P2Username"),
		"b1": main.get_node("%P1ActionButtons"),
		"b2": main.get_node("%P2ActionButtons"),
		"p1": main.get_node("%P1Portrait"),
		"p2": main.get_node("%P2Portrait"),
	}
	for side in [1, 2]:
		var row = _nodes["b%d" % side]
		_nodes["lm_tex%d" % side] = row.get_node_or_null("%LastMoveTexture")
		_nodes["lm_lbl%d" % side] = row.get_node_or_null("%LastMoveLabel")
		_nodes["lm_dat%d" % side] = row.get_node_or_null("%LastMoveData")
		_nodes["brow%d" % side] = row.get_node_or_null("%BottomRow")
		var cc = main.get_node_or_null("%%P%dComboCounter" % side)
		_nodes["cc_dmg%d" % side] = cc.get_node_or_null("P%dDmgLabel" % side) if cc != null else null
	_hud_layer = main.get_node("%HudLayer")
	_hud = HUD.instance()
	# First child of the vanilla HUD root: drawn under the portraits, hidden by F1.
	var root = _hud_layer.get_node("HudLayer")
	root.add_child(_hud)
	root.move_child(_hud, 0)
	_hud.visible = false
	_info.name = "GearTurnInfo"
	_hud.add_child(_info)
	_hud_font = _hud.get_node("Ticks").get_font("font")
	_info.setup(_hud_font)
	main.connect("game_started", self, "_request_start")
	process_priority = 100
	set_enabled(enabled)


func set_enabled(on: bool) -> void:
	enabled = on
	_needs_snap = true
	if main == null or on == _applied:
		return
	_applied = on
	if not on:
		for side in [1,2]:
			_restore_portrait_mode(side)
		_pending_start = false
		_menus.clear()
		_reset_turn_ui()
	else:
		_menus.apply(main, _hud_font)
	_fade("%Timer", "modulate", on)
	_fade("%WinLabel", "modulate", on and _ko_enabled())
	for side in [1, 2]:
		_fade_side(side, on and current_game() != null and not _custom[side])
	var sign_ = 1 if on else -1
	for path in MOVED:
		_shift(main.get_node_or_null(path), MOVED[path] * sign_)
	for side in [1, 2]:
		var buttons = main.get_node("%%P%dActionButtons" % side)
		_shift(buttons.get_node_or_null(WHEELS), WHEEL_LIFT * sign_)
		var last = buttons.get_node_or_null("%LastMoveTexture")
		if last != null:
			if on:
				_last_move[side] = [last.margin_top, last.margin_bottom]
			elif _last_move.has(side):
				last.margin_top = _last_move[side][0]
				last.margin_bottom = _last_move[side][1]


func _fade_side(side: int, fade: bool) -> void:
	for path in REPLACED:
		_fade(path % side, "modulate", fade)
	_fade(CANCEL_TEXT[side], "self_modulate", fade)


# Some modded fighters reskin or replace their own side of the HUD. Leave that side
# exactly as they made it.
func _has_own_hud(side: int) -> bool:
	var bar = main.get_node("%%P%dHealthBar" % side)
	if not main.get_node("%%P%dPortrait" % side).visible or bar.texture_over != PLAIN_FRAME[side]:
		return true
	for child in bar.get_children():
		var plain = false
		for part in PLAIN_PARTS:
			plain = plain or child.name.ends_with(part)
		if not plain and child is CanvasItem and child.visible and not child.is_queued_for_deletion():
			return true
	return false


func _fade(path: String, property: String, fade: bool) -> void:
	var node = main.get_node_or_null(path)
	if node == null or fade == _fades.has(path):
		return
	var color = node.get(property)
	if fade:
		_fades[path] = color.a
		color.a = 0.0
	else:
		color.a = _fades[path]
		_fades.erase(path)
	node.set(property, color)


func _shift(node, by: Vector2) -> void:
	if node != null:
		node.margin_left += by.x
		node.margin_right += by.x
		node.margin_top += by.y
		node.margin_bottom += by.y


# The running match, or null when there is none.
func current_game():
	var game = _hud_layer.game
	if is_instance_valid(game) and is_instance_valid(game.get_player(1)) and is_instance_valid(game.get_player(2)):
		return game
	return null


func popup(side: int, kind: String, text: String = "", tag: String = "") -> void:
	if _hud.visible:
		_hud.popup(side, kind, text, tag, int(_option("popup_style", 0)))


func _exit_tree() -> void:
	if is_instance_valid(_select_skin):
		_select_skin.clear()
		_select_skin = null
	_menus.clear()
	_stop_intro()


func _update_select():
	var css = main.get_node_or_null("%CharacterSelect") if is_instance_valid(main) else null
	if enabled and css != null and css.is_visible_in_tree() and css.searchBar != null and _option("character_select",true):
		var style = int(_option("character_select_style", 0))
		if not is_instance_valid(_select_skin):
			for child in css.get_children():
				if child.get_script() == SelectSkin or child.name.begins_with("GearSelect"):
					if child.has_method("clear"):
						child.clear()
					else:
						css.remove_child(child)
						child.queue_free()
			_select_skin = SelectSkin.new()
			_select_skin.setup(css, style)
		elif _select_skin.style != style:
			_select_skin.clear()
			_select_skin = SelectSkin.new()
			_select_skin.setup(css, style)
		_select_skin.refresh()
	elif is_instance_valid(_select_skin):
		_select_skin.clear()
		_select_skin = null


func _process(delta: float) -> void:
	_update_select()
	var game = current_game()
	var ready = enabled and game != null
	_hud.visible = ready
	if main != null:
		_fade("%WinLabel", "modulate", enabled and _ko_enabled())
	if not ready:
		_reset_turn_ui()
		if _game != null and game == null:
			for side in [1, 2]:
				_restore_portrait_mode(side)
				_fade_side(side, false)
			_game = null
		_needs_snap = true
		return
	# Match start, undo and replay seeks jump: skip the animations.
	var seeking = _replays.resimulating
	var new_match = game != _game
	if new_match:
		_hud.new_match()
	if not new_match and (game.current_tick < _tick or seeking) and not _needs_snap:
		for side in [1,2]:
			_hud.get_node("Popup%d" % side).clear()
	if game != _game or game.current_tick < _tick or seeking:
		_needs_snap = true
		_hud_check = 0
	_update_intro(game, new_match, seeking or (not new_match and game.current_tick < _tick))
	_game = game
	_tick = game.current_tick
	var restore = bool(_option("restore_fighter_hud", false))
	if restore != _restore_fighter_hud or _hud_check <= 0:
		_restore_fighter_hud = restore
		_hud_check = 20
		for side in [1, 2]:
			var custom = restore and _has_own_hud(side)
			if new_match or custom != _custom[side]:
				_custom[side] = custom
				_fade_side(side, not custom)
				_hud.show_side(side, not custom)
	else:
		_hud_check -= 1
	for side in [1, 2]:
		if not _custom[side]:
			_sync_portrait(side)
		else:
			_restore_portrait_mode(side)
	# Some fighters slide the vanilla bars off the top for cutscenes. Go with them.
	var away = clamp(_nodes["hp1"].rect_position.y, -100, 0)
	var vw = _hud.get_viewport_rect().size.x
	_hud.rect_position = Vector2(round(max(0.0, (vw - 640.0) * 0.5)), round(away))
	_hud.modulate.a = clamp(1.0 + away / 80.0, 0.0, 1.0)
	var cs_mode = int(_option("combo_scale", 0))
	var allow_scale = cs_mode == 0 or (cs_mode == 1 and _replays.playback)
	var state = {"ticks": game.get_ticks_left(), "combo_style": _combo_style(), "combo_scale": allow_scale, 1: _read(game, 1), 2: _read(game, 2)}
	# Watching a replay, or the match is over: no action buttons to sit on.
	var no_buttons = state[1].panel_top < 0 and state[2].panel_top < 0
	state.watching = no_buttons and ((_replays.playback and not _replays.resimulating) or game.game_finished)
	state.floor_y = min(340.0, _nodes["opt_bar"].rect_global_position.y - 2)
	_hud.show_state(state, _needs_snap, delta)
	_update_turn_ui()
	_needs_snap = false


func _restore_portrait_mode(side):
	if _portrait_modes.has(side):
		var node = main.get_node("%%P%dPortrait" % side)
		if node.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED:
			node.stretch_mode = _portrait_modes[side]
		_portrait_modes.erase(side)


func _portrait_art_size(tex: Texture) -> float:
	if tex == null:
		return 0.0
	if _portrait_sizes.has(tex):
		return _portrait_sizes[tex]
	var sz = float(max(tex.get_width(), tex.get_height()))
	if sz > 64.0 and sz <= 1024.0 and not (tex is AnimatedTexture) and not (tex is ViewportTexture):
		var im = tex.get_data()
		if im != null and im.get_width() > 0:
			if im.is_compressed():
				im.decompress()
			if not im.is_compressed():
				var used = im.get_used_rect()
				if used.size.x > 0 and used.size.y > 0:
					sz = float(max(used.size.x, used.size.y))
	_portrait_sizes[tex] = sz
	return sz


# Some fighters hide the game's portrait and draw their own inside the
# health bar. Reuse the original texture and style without unhiding their node.
func _sync_portrait(side: int) -> void:
	var original = _nodes["p%d" % side]
	# Measure the actual non-transparent artwork bounds, not the padded canvas,
	# so modded sprites on >128px padded sheets stay crisp 1:1 instead of shrinking.
	var tex = original.texture
	if _portrait_art_size(tex) > 128.0:
		if original.stretch_mode == TextureRect.STRETCH_KEEP_CENTERED:
			_portrait_modes[side] = original.stretch_mode
			original.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		_restore_portrait_mode(side)
	var missing = not original.visible or original.modulate.a == 0 or original.self_modulate.a == 0
	var copy = _portraits.get(side)
	if not missing:
		if copy != null:
			copy.visible = false
		return
	if copy == null:
		copy = TextureRect.new()
		copy.expand = true
		copy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		copy.rect_size = Vector2(40, 40)
		copy.rect_position = Vector2(32, 14)
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.get_node("P%d" % side).add_child(copy)
		_portraits[side] = copy
	copy.visible = true
	if copy.texture != original.texture:
		copy.texture = original.texture
	if copy.material != original.material:
		copy.material = original.material


func _read(game, side: int) -> Dictionary:
	var f = game.get_player(side)
	var full = float(max(1, _get(f, "MAX_HEALTH", 1)))
	var hp = max(f.get_visual_hp(), 0) / full
	var name_label = _nodes["u%d" % side]
	var buttons = _nodes["b%d" % side]
	var panel_top = -1.0
	if buttons.is_visible_in_tree():
		var row = _nodes["brow%d" % side]
		panel_top = (row if row != null else buttons).rect_global_position.y
		var last = _nodes["lm_tex%d" % side]
		if last != null:
			last.rect_global_position.y = LAST_MOVE_Y
	var predicted = -1.0
	if is_instance_valid(game.ghost_game) and is_instance_valid(game.ghost_game.get_player(side)):
		predicted = max(game.ghost_game.get_player(side).get_visual_hp(), 0) / full
	return {
		"char_name": _character_name(game, side, name_label.text),
		"name": name_label.text,
		"name_color": name_label.get_color("font_color") if name_label.has_color_override("font_color") else Color("f4f1e8"),
		"hp": hp,
		"trail": max(hp, _get(f, "trail_hp", 0) / full),
		"predicted": predicted,
		"armor": 1 if f.has_armor() else (2 if f.has_projectile_armor() else 0),
		"hp_text": "%d / %d" % [f.hp * 10, full * 10] if _global.show_health_count else "",
		"burst": _get(f, "burst_meter", 0) / float(max(1, _get(f, "MAX_BURST_METER", 1))),
		"burst_ready": _get(f, "bursts_available", 0) > 0,
		"burst_enabled": _get(f, "burst_enabled", true),
		"cancels": int(_get(f, "feints", 0)),
		"cancels_max": int(_get(f, "num_feints", 0)),
		"air": int(_get(f, "air_movements_left", 0)),
		"air_max": int(_get(f, "num_air_movements", 0)),
		"air_bar": _get(f, "air_option_bar", 0) / float(max(1, _get(f, "air_option_bar_max", 1))) if _get(f, "use_air_option_bar", false) else -1.0,
		"super": _get(f, "super_meter", 0) / float(max(1, _get(f, "MAX_SUPER_METER", 1))),
		"level": int(_get(f, "supers_available", 0)),
		"combo": int(_get(f, "visible_combo_count", 0)),
		"combo_damage": int(_get(f, "combo_damage", 0)) * 10,
		"combo_dmg_text": _nodes["cc_dmg%d" % side].text if is_instance_valid(_nodes.get("cc_dmg%d" % side)) else "",
		"panel_top": panel_top,
	}


# Modded fighters may lack or rename a property.
func _get(object, property: String, default):
	var value = object.get(property)
	return default if value == null else value


func _character_name(game, side: int, fallback: String) -> String:
	var md = _get(game, "match_data", null)
	if md is Dictionary:
		var chars = md.get("selected_characters", {})
		if chars is Dictionary and chars.has(side):
			var entry = chars[side]
			if entry is Dictionary and entry.has("name"):
				var raw = str(entry["name"])
				var glob = get_node_or_null("/root/Global")
				if glob != null and glob.has_method("character_display_name"):
					var disp = str(glob.character_display_name(raw)).strip_edges()
					if disp != "":
						return disp
				if raw.strip_edges() != "":
					return raw
	return fallback


func _option(key: String, default):
	if not is_instance_valid(_opt_page):
		if not is_instance_valid(_mod_options):
			_mod_options = get_node_or_null("/root/Main/ModOptions")
		if _mod_options == null or _mod_options.menu == null:
			return default
		var menus = _mod_options.menu.menus
		if not menus.has("GearHUD"):
			return default
		_opt_page = menus["GearHUD"]
	return _opt_page.current_values.get(key, default)


func _ko_enabled() -> bool:
	return bool(_option("ko", true))


func _combo_style() -> int:
	return int(_option("combo_style", 1))


# Only the real match-start signal arms an intro. Undo rebuilds Game without it.
func _request_start() -> void:
	_pending_start = enabled and bool(_option("round_start", true))


func _release_intro_hold() -> void:
	if _intro_hold:
		_intro_hold = false
		var glob = get_node_or_null("/root/Global")
		if glob != null:
			glob.frame_advance = false


func _stop_intro() -> void:
	_release_intro_hold()
	if is_instance_valid(_intro):
		_intro.visible = false
		_intro.queue_free()
	_intro = null


func _update_intro(game, new_match, seeking) -> void:
	if new_match:
		_stop_intro()
	if seeking or game.game_finished or _global.ui_hidden:
		_pending_start = false
		_stop_intro()
		return
	var replay_start = _replays.playback and game.current_tick <= 2 and _intro_for != game
	if (_pending_start or replay_start) and bool(_option("round_start", true)) and _intro_for != game:
		_pending_start = false
		_intro_for = game
		_intro = RoundStart.new()
		_intro.setup(_character_name(game, 1, "P1"), _character_name(game, 2, "P2"))
		_hud.add_child(_intro)
	if is_instance_valid(_intro) and _replays.playback and not _replays.resimulating:
		if not _intro_hold and not _global.frame_advance:
			_intro_hold = true
		if _intro_hold:
			_global.frame_advance = true
	elif _intro_hold:
		_release_intro_hold()
	if is_instance_valid(_intro) and (not _option("round_start", true) or (not _replays.playback and game.current_tick > 2)):
		_stop_intro()


func _reset_turn_ui() -> void:
	_stop_intro()
	for path in ["%AdvantageLabel", "%BlockAdvantageLabel"]:
		_fade(path, "modulate", false)
	for side in _last_alpha.keys():
		var row = main.get_node("%%P%dActionButtons" % side)
		row.get_node("%LastMoveTexture").modulate.a = _last_alpha[side]
	_last_alpha.clear()


func _advantage(path, on):
	var label = main.get_node(path)
	var text = label.text.get_slice(":",1).strip_edges()
	var valid = on and label.is_visible_in_tree() and text.is_valid_integer() and int(text) != 0
	_fade(path, "modulate", valid)
	return text if valid else ""


func _update_turn_ui() -> void:
	var banner = bool(_option("advantage", true))
	_info.show_advantage(_advantage("%AdvantageLabel",banner), _advantage("%BlockAdvantageLabel",banner), _hud._super_y)
	var plates = bool(_option("last_moves", true))
	for side in [1,2]:
		var tex = _nodes["lm_tex%d" % side]
		var use_plate = plates and not _custom[side]
		if use_plate or is_instance_valid(_intro):
			if not _last_alpha.has(side):
				_last_alpha[side] = tex.modulate.a
			tex.modulate.a = 0
		elif _last_alpha.has(side):
			tex.modulate.a = _last_alpha[side]
			_last_alpha.erase(side)
		_info.show_move(side,tex,_nodes["lm_lbl%d" % side],_nodes["lm_dat%d" % side],
			use_plate and not is_instance_valid(_intro))
