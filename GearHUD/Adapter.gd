extends Node
# The only file that reads the match. It turns it into a plain dictionary for Hud.gd
# and tidies the vanilla HUD out of the way. It never changes the match itself.

signal intro_called(line)
signal intro_cut_short

const Art = preload("res://GearHUD/Art.gd")
const SelectSkin = preload("res://GearHUD/hud/CharacterSelect.gd")
var _select_skin = null
const TurnInfo = preload("res://GearHUD/hud/TurnInfo.gd")
const RoundStart = preload("res://GearHUD/RoundStart.gd")
const MenuSkin = preload("res://GearHUD/hud/MenuSkin.gd")
const HUD = preload("res://GearHUD/hud/Hud.tscn")
const OwnBars = preload("res://GearHUD/OwnBars.gd")
const ComboStage = preload("res://GearHUD/hud/ComboStage.gd")

# Vanilla pieces this HUD replaces, per player (%d). Faded instead of hidden, because
# the game keeps updating them and reads their visibility.
const REPLACED = [
	"%%P%dHealthBar", "%%P%dBurstMeter", "%%P%dUsername", "%%P%dAirMovementLabel", "%%P%dComboCounter",
	"%%P%dFeintDisplay", "%%P%dCounterLabel", "%%P%dSuperContainer", "%%ActiveP%dSuperContainer", "%%ActiveP%dNumSupers",
]
# Of those, the ones that make way for call-outs instead of the bars at the top.
const CALLS = ["%%P%dComboCounter", "%%P%dCounterLabel"]
# These two carry labels that are still needed, so only their own text is faded.
const CANCEL_TEXT = {1: "HudLayer/HudLayer/FeintDisplay/Label", 2: "HudLayer/HudLayer/FeintDisplay/Label2"}
# What a health bar looks like when no fighter has touched it.
const PLAIN_FRAME = {1: preload("res://ui/healthbar2.png"), 2: preload("res://ui/healthbar_p2_2.png")}
const PLAIN_PARTS = ["HealthBarTrail", "GhostHealthBar", "HpCount",
	"HealthAmount", "LethalIndicator", "P1HH", "P2HH"]  # what other mods add to every match
# Vanilla labels that stay, moved out from under the new pieces.
const MOVED = {
	"%AdvantageLabel": Vector2(0, -7), "%BlockAdvantageLabel": Vector2(0, -7),
	"%NeutralLabel": Vector2(0, 42),
}
# And these make way for the combo number, whoever draws the bars.
const MOVED_FOR_COMBO = {
	"%P1AdvantageLabel": Vector2(60, 44), "%P1SadnessLabel": Vector2(60, 44), "%P1BraceLabel": Vector2(60, 44), "%P1GuardBreakLabel": Vector2(60, 44),
	"%P2AdvantageLabel": Vector2(-60, 44), "%P2SadnessLabel": Vector2(-60, 44), "%P2BraceLabel": Vector2(-60, 44), "%P2GuardBreakLabel": Vector2(-60, 44),
}
# What a fighter keeps beside the health bars, such as Cowboy's bullets. It is drawn over
# this HUD, so it moves in from where the pop-ups land.
const EXTRAS = "%ActivePlayerInfoContainer"
const EXTRAS_INSET = 104.0
# Ranked Utilities and Quality Of Life write each player's sadness under the portrait, where
# this HUD's ring would cut into it.
const SADNESS = {"P%dSadness": 3.0, "P%dSDNSS": 3.0}
# The DI wheel and per-fighter toggles hang into the slot the super bars use.
const WHEELS = "TopRow/Panel/TopRowDataContainer"
const WHEEL_LIFT = Vector2(0, -9)
const LAST_MOVE_Y = 80.0
const MOVE_DROP = 14
const PORTRAIT_CENTER = Vector2(52, 34)

# For other mods. `enabled` is the whole match HUD. `bars` is only the part at the top, for a
# mod that draws its own there: pop-ups, combo counter, intro and voices stay on without it.
# `look` picks the bars' look over Mod Options: 0 leaves it alone, 1 pixel, 2 Strive.
# `clear_y` is how far down the other mod's own pieces reach near the edges.
var enabled = true setget set_enabled
var bars = true setget set_bars
var look = 0
var clear_y = 0.0
var main = null

var _hud = null
var _combo = null
var _hud_font = null
var _hud_layer = null
var _fades = {}
var _applied = false
var _applied_bars = false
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
var _menus = MenuSkin.new()
var _info = TurnInfo.new()
var _intro = null
var _intro_hold = false  # a replay is waiting for the full intro
var _intro_turn = null
var _intro_for = null
var _pending_start = false
var _last_alpha = {}
var _bottom_rest = 0.0
var _super_top = false
var _names = {}  # looked up once a match


func start(new_main) -> void:
	main = new_main
	_replays = get_node("/root/ReplayManager")
	_global = get_node("/root/Global")
	_opt_page = null
	_nodes = {
		"hp1": main.get_node("%P1HealthBar"),
		"hp2": main.get_node("%P2HealthBar"),
		"opt_bar": main.get_node("%OptionsBarContainer"),
		"adv": main.get_node("%AdvantageLabel"),
		"badv": main.get_node("%BlockAdvantageLabel"),
		"u1": main.get_node("%P1Username"),
		"u2": main.get_node("%P2Username"),
		"b1": main.get_node("%P1ActionButtons"),
		"b2": main.get_node("%P2ActionButtons"),
		"p1": main.get_node("%P1Portrait"),
		"p2": main.get_node("%P2Portrait"),
		"bottom": main.get_node("%BottomBar"),
	}
	_bottom_rest = _nodes["bottom"].margin_bottom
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
	_apply()


func set_bars(on: bool) -> void:
	bars = on
	_needs_snap = true
	_apply()


# Whether anything of this HUD shows, and whether its bars do.
func active() -> bool:
	return enabled and (bars or bool(_option("callouts_with_styles", true)))


func bars_on() -> bool:
	return enabled and bars


func has_strive() -> bool:
	return Art.available()


func _apply() -> void:
	if main == null:
		return
	if active() != _applied:
		_applied = active()
		_apply_calls(_applied)
		_needs_snap = true
	if bars_on() != _applied_bars:
		_applied_bars = bars_on()
		_apply_bars(_applied_bars)
		_needs_snap = true
	for side in [1, 2]:
		_show_side(side)


func _apply_calls(on: bool) -> void:
	if not on:
		for side in [1,2]:
			_restore_portrait(side)
		_pending_start = false
		_menus.clear()
		_reset_turn_ui()
	else:
		_menus.apply(main, _hud_font)
	_fade("%WinLabel", "modulate", on and _ko_enabled())
	var sign_ = 1 if on else -1
	for path in MOVED_FOR_COMBO:
		_shift(main.get_node_or_null(path), MOVED_FOR_COMBO[path] * sign_)
	var extras = main.get_node_or_null(EXTRAS)
	if extras != null:
		extras.margin_left += EXTRAS_INSET * sign_
		extras.margin_right -= EXTRAS_INSET * sign_


func _apply_bars(on: bool) -> void:
	_hud.set_bars(on)
	_lower_sadness(on)
	if not on:
		for side in [1, 2]:
			_tidy_notes(side, false)
	_fade("%Timer", "modulate", on)
	var sign_ = 1 if on else -1
	for path in MOVED:
		_shift(main.get_node_or_null(path), MOVED[path] * sign_)
	if not on:
		for side in [1, 2]:
			_restore_portrait(side)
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


func _show_side(side: int) -> void:
	_fade_side(side, active() and current_game() != null and not _custom[side])
	_hud.show_side(side, bars_on() and not _custom[side])


func _fade_side(side: int, fade: bool) -> void:
	for path in REPLACED:
		_fade(path % side, "modulate", fade and (bars_on() or path in CALLS))
	_fade(CANCEL_TEXT[side], "self_modulate", fade and bars_on())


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


# Where full-screen pieces go: over the HUD, and hidden along with it.
func hud_root():
	return _hud.get_parent()


func popup(side: int, kind: String, text: String = "", tag: String = "") -> void:
	if _hud.visible:
		_hud.clear_y = 0.0 if bars_on() else clear_y
		_hud.popup(side, kind, text, tag, int(_option("popup_style", 0)))


func small_counter(side: int, strength: float) -> void:
	if _hud.visible:
		_hud.clear_y = 0.0 if bars_on() else clear_y
		_hud.small_counter(side, strength)


func clear_small_counter(side: int) -> void:
	_hud.clear_small_counter(side)


func _exit_tree() -> void:
	Art.CACHE.clear()  # let go of fonts and textures while the renderer is still up
	if is_instance_valid(_select_skin):
		_select_skin.clear()
		_select_skin = null
	_menus.clear()
	_stop_intro()


func _update_select():
	var css = main.get_node_or_null("%CharacterSelect") if is_instance_valid(main) else null
	# Not tied to `enabled`: other mods switch the match HUD off to show their own.
	if css != null and css.is_visible_in_tree() and css.searchBar != null and _option("character_select",true):
		var style = int(_option("character_select_style", 0))
		var strive = _strive_font()
		if not is_instance_valid(_select_skin):
			for child in css.get_children():
				if child.get_script() == SelectSkin or child.name.begins_with("GearSelect"):
					if child.has_method("clear"):
						child.clear()
					else:
						css.remove_child(child)
						child.queue_free()
			_select_skin = SelectSkin.new()
			_select_skin.setup(css, style, strive)
		elif _select_skin.style != style or _select_skin.strive != strive:
			_select_skin.clear()
			_select_skin = SelectSkin.new()
			_select_skin.setup(css, style, strive)
		_select_skin.refresh()
	elif is_instance_valid(_select_skin):
		_select_skin.clear()
		_select_skin = null


func _process(delta: float) -> void:
	_update_select()
	if active() != _applied:
		_apply()  # the menu option changed
	var game = current_game()
	var ready = active() and game != null
	_hud.visible = ready
	_super_top = ready and bars_on() and _super_on_top()
	if main != null:
		_fade("%WinLabel", "modulate", active() and _ko_enabled())
	if not ready:
		if is_instance_valid(_combo):
			_combo.visible = false
		_reset_turn_ui()
		if _game != null and game == null:
			for side in [1, 2]:
				_restore_portrait(side)
				_fade_side(side, false)
			_game = null
		_needs_snap = true
		return
	# Match start, undo and replay seeks jump: skip the animations.
	var seeking = _replays.resimulating
	var new_match = game != _game
	if new_match:
		_names.clear()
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
		_lower_sadness(bars_on())
		for side in [1, 2]:
			var custom = (restore and _has_own_hud(side)) or OwnBars.has(_option(OwnBars.KEY, ""), _character_name(game, side, ""))
			if new_match or custom != _custom[side]:
				_custom[side] = custom
				_show_side(side)
			_tidy_notes(side, bars_on() and not custom)
	else:
		_hud_check -= 1
	for side in [1, 2]:
		if not _custom[side] and bars_on():
			_sync_portrait(side)
		else:
			_restore_portrait(side)
	# Some fighters slide the vanilla bars off the top for cutscenes. Go with them.
	var away = clamp(_nodes["hp1"].rect_position.y, -100, 0)
	var vw = _hud.get_viewport_rect().size.x
	_hud.rect_position = Vector2(round(max(0.0, (vw - 640.0) * 0.5)), round(away))
	_hud.modulate.a = clamp(1.0 + away / 80.0, 0.0, 1.0)
	# The bottom of the HUD leaves downwards. Undo the slide above for the pieces that sit there.
	var bottom_away = clamp(_nodes["bottom"].margin_bottom - _bottom_rest, 0, 120) - round(away)
	var cs_mode = int(_option("combo_scale", 0))
	# 0 always, 1 also in a replay with the HUD hidden, 2 in replays only, hidden HUD or not
	var combo_show = int(_option("combo_show", 0))
	var allow_scale = cs_mode == 0 or (cs_mode == 1 and _replays.playback)
	var exact = _exact()
	var state = {"ticks": min(game.get_ticks_left(), game.time), "combo_style": _combo_style(), "combo_scale": allow_scale, "combo_words": bool(_option("combo_words", true)), "strive_font": _strive_font(), "strive_art": _strive_art(), "super_top": _super_top, "bottom_away": round(bottom_away), 1: _read(game, 1, exact), 2: _read(game, 2, exact)}
	# Watching a replay, or the match is over: no action buttons to sit on.
	var no_buttons = state[1].panel_top < 0 and state[2].panel_top < 0
	state.watching = no_buttons and ((_replays.playback and not _replays.resimulating) or game.game_finished)
	state.floor_y = min(340.0, _nodes["opt_bar"].rect_global_position.y - 2)
	_hud.show_state(state, _needs_snap, delta)
	_update_combo(game, state, combo_show)
	_update_turn_ui()
	_needs_snap = false


# The counters live in the match. A new match, an undo or a replay brings a new pair. With the
# HUD hidden (F1), a replay can still show them.
func _update_combo(game, state: Dictionary, combo_show: int) -> void:
	if not is_instance_valid(_combo) or _combo.get_parent() != game:
		_combo = ComboStage.new()
		_combo.popups = [_hud.get_node("Popup1"), _hud.get_node("Popup2")]
		game.add_child(_combo)
		_needs_snap = true
	var on = combo_show > 0 and _replays.playback if _global.ui_hidden else combo_show != 2 or _replays.playback
	_combo.set_shown(on)
	_combo.offset = _hud.rect_position
	_combo.modulate.a = _hud.modulate.a
	_combo.show_state(state, [_strive_font(), _strive_art()], on, _needs_snap)


# 0 bottom, 1 under the health bar, 2 wherever the base game has its own meter: under the
# health bar while playing, at the bottom while a replay runs.
func _super_on_top() -> bool:
	var place = int(_option("super_position", 0))
	if place != 2:
		return place == 1
	var bar = main.get_node_or_null("%ActivePlayer")
	return bar != null and bar.visible


func _lower_sadness(on: bool) -> void:
	for side in [1, 2]:
		for part in SADNESS:
			var label = _nodes["p%d" % side].get_node_or_null(part % side)
			if label != null and label.has_meta("gear_lowered") != on:
				if on:
					# Ranked Utilities writes over Quality Of Life's when both are there.
					var by = SADNESS[part]
					if part == "P%dSadness" and _nodes["p%d" % side].has_node("P%dSDNSS" % side):
						by += 14
					_shift(label, Vector2(0, by))
					label.set_meta("gear_lowered", by)
				else:
					_shift(label, Vector2(0, -label.get_meta("gear_lowered")))
					label.remove_meta("gear_lowered")


# Pop-ups keep clear of the sadness, and this health bar draws Quality Of Life's sections itself:
# that mod's are one picture made for the game's own bars, and cut across the text and the burst.
func _tidy_notes(side: int, on: bool) -> void:
	var foot = 0.0
	for part in SADNESS:
		var label = _nodes["p%d" % side].get_node_or_null(part % side)
		if on and label != null and label.visible:
			foot = max(foot, label.rect_global_position.y + label.rect_size.y - _hud.rect_position.y)
	_hud.notes_y[side] = foot
	# That mod counts its two pictures from the other side.
	var lines = main.get_node_or_null("HudLayer/HudLayer/HPD/P%dLNS" % (3 - side))
	if lines != null:
		lines.modulate.a = 0.0 if on else 1.0
	_hud.get_node("P%d/Health" % side).set_sections(6 if on and lines != null and lines.is_visible_in_tree() else 0)


# Which exact numbers to write on the bars: health, super, burst. It goes by what Quality Of
# Life and Ranked Utilities are set to show, since this HUD covers theirs.
func _exact() -> Array:
	var qol = _page_values("QOL")
	var ranked = _page_values("RankedUtilities")
	var by_qol = bool(qol.get("mod_on", false))
	var by_ranked = bool(ranked.get("on", false))
	var plain = (by_qol and bool(qol.get("hp_accurate", false))) or (by_ranked and bool(ranked.get("accurate", false)))
	return [by_ranked or (by_qol and bool(qol.get("hp_display", true))), by_qol and bool(qol.get("super_label", true)),
		by_qol and bool(qol.get("burst_label", true)), 1 if plain else 10]


# Another mod's page in Mod Options, empty without the mod.
func _page_values(key: String) -> Dictionary:
	if not is_instance_valid(_mod_options) or _mod_options.menu == null or not _mod_options.menu.menus.has(key):
		return {}
	return _mod_options.menu.menus[key].current_values


func _restore_portrait(side):
	if _portraits.has(side):
		_portraits[side].visible = false


func _sync_portrait(side: int) -> void:
	# Leave the game's portrait alone, including oversized art and effects
	# extending beyond the ring. Only replace a portrait a fighter has hidden.
	var original = _nodes["p%d" % side]
	var missing = not original.visible or original.modulate.a == 0 or original.self_modulate.a == 0
	if not missing or original.texture == null:
		_restore_portrait(side)
		return
	var copy = _portraits.get(side)
	if copy == null:
		copy = TextureRect.new()
		copy.expand = true
		copy.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.get_node("P%d" % side).add_child(copy)
		_portraits[side] = copy
	copy.visible = true
	if copy.rect_size != original.rect_size:
		copy.rect_size = original.rect_size
		copy.rect_position = PORTRAIT_CENTER - copy.rect_size * 0.5
	if copy.texture != original.texture:
		copy.texture = original.texture
	if copy.material != original.material:
		copy.material = original.material
	# The sadness labels hang off the portrait, so they went with it.
	for part in SADNESS:
		var key = part % side
		var label = original.get_node_or_null(key)
		var twin = copy.get_node_or_null(key)
		if label == null:
			if twin != null:
				twin.visible = false
			continue
		if twin == null:
			twin = Label.new()
			twin.name = key
			twin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			twin.align = label.align
			twin.add_font_override("font", label.get_font("font"))
			copy.add_child(twin)
		twin.visible = label.visible
		if twin.text != label.text:
			twin.text = label.text
		twin.rect_size = label.rect_size
		twin.rect_global_position = label.rect_global_position
		var tint = original.modulate
		tint.a = 1.0
		twin.modulate = label.modulate * tint


func _read(game, side: int, exact: Array) -> Dictionary:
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
		if last != null and bars_on():
			last.rect_global_position.y = LAST_MOVE_Y
	var burst_full = int(_get(f, "MAX_BURST_METER", 1))
	var super_full = int(_get(f, "MAX_SUPER_METER", 1))
	var burst_ready = _get(f, "bursts_available", 0) > 0
	# The Lethal Indicator mod blinks its own picture on the bar this HUD covers.
	var blinker = _nodes["hp%d" % side].get_node_or_null("P%dLethalIndicator" % side)
	var predicted = -1.0
	var lethal = false
	if is_instance_valid(game.ghost_game) and is_instance_valid(game.ghost_game.get_player(side)):
		var ghost = game.ghost_game.get_player(side)
		predicted = max(ghost.get_visual_hp(), 0) / full
		# Real health, not the length of the bar: 1 HP left looks empty and is not a kill.
		lethal = _get(ghost, "hp", 1) <= 0 and _get(f, "hp", 0) > 0 and not game.game_finished and bool(_option("lethal", true))
	return {
		"char_name": _character_name(game, side, name_label.text),
		"name": name_label.text,
		"name_color": name_label.get_color("font_color") if name_label.has_color_override("font_color") else Color("f4f1e8"),
		"hp": hp,
		"trail": max(hp, _get(f, "trail_hp", 0) / full),
		"predicted": predicted,
		"lethal": lethal,
		"lethal_mod": blinker != null,
		"lethal_icon": blinker.texture if blinker != null and blinker.visible else null,
		"armor": 1 if f.has_armor() else (2 if f.has_projectile_armor() else 0),
		"hp_text": "%d / %d" % [max(f.hp, 0) * exact[3], full * exact[3]] if exact[0] or _global.show_health_count else "",
		"super_text": "%d / %d" % [_get(f, "super_meter", 0), super_full] if exact[1] else "",
		"burst_text": "%d / %d" % [_get(f, "burst_meter", 0), burst_full] if exact[2] and not burst_ready else "",
		"burst": _get(f, "burst_meter", 0) / float(max(1, burst_full)),
		"burst_ready": burst_ready,
		"burst_enabled": _get(f, "burst_enabled", true),
		"cancels": int(_get(f, "feints", 0)),
		"cancels_max": int(_get(f, "num_feints", 0)),
		"air": int(_get(f, "air_movements_left", 0)),
		"air_max": int(_get(f, "num_air_movements", 0)),
		"air_bar": _get(f, "air_option_bar", 0) / float(max(1, _get(f, "air_option_bar_max", 1))) if _get(f, "use_air_option_bar", false) else -1.0,
		"super": _get(f, "super_meter", 0) / float(max(1, super_full)),
		"level": int(_get(f, "supers_available", 0)),
		"combo": int(_get(f, "visible_combo_count", 0)),
		"combo_damage": int(_get(f, "combo_damage", 0)) * 10,
		"combo_dmg_text": _nodes["cc_dmg%d" % side].text if is_instance_valid(_nodes.get("cc_dmg%d" % side)) else "",
		"panel_top": panel_top,
	}


# Modded fighters may lack or rename a property.
func _get(object, property: String, default):
	var value = object.get(property) if is_instance_valid(object) else null
	return default if value == null else value


func _character_name(game, side: int, fallback: String) -> String:
	if not _names.has(side):
		_names[side] = _find_name(game, side)
	return _names[side] if _names[side] != "" else fallback


func _find_name(game, side: int) -> String:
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
	return ""


func _strive_font() -> bool:
	return (look == 2 if look > 0 else int(_option("text_font", 0)) == 1) and Art.available()


func _strive_art() -> bool:
	return (look == 2 if look > 0 else int(_option("hud_art", 0)) == 1) and Art.available()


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
	_pending_start = active() and bool(_option("round_start", true))


func _on_intro_called(line: String) -> void:
	emit_signal("intro_called", line)


func _release_intro_hold() -> void:
	if _intro_hold:
		_intro_hold = false
		_global.frame_advance = false


func _stop_intro() -> void:
	_release_intro_hold()
	if is_instance_valid(_intro):
		emit_signal("intro_cut_short")
		_intro.visible = false
		_intro.queue_free()
	_intro = null


# Spectators and network catch-up also use replay playback. They get no intro.
func _local_replay(game) -> bool:
	if not _replays.playback or _replays.resimulating or not game.singleplayer or game.spectating or game.started_multiplayer:
		return false
	var network = get_node("/root/Network")
	return not (network.multiplayer_active or network.relay_spectating or get_node("/root/SteamLobby").SPECTATING)


func _update_intro(game, new_match, seeking) -> void:
	if new_match:
		_stop_intro()
	if seeking or game.game_finished or _global.ui_hidden:
		_pending_start = false
		_stop_intro()
		return
	# Only a replay that was just opened gets an intro, never the restarts after it. The full one
	# holds the first recorded move until it is over. The short one is LET'S ROCK! over the half
	# second the game itself pauses for.
	var local_replay = _local_replay(game)
	var replay_intro = int(_option("replay_intro", 0))
	var no_intro = local_replay and (_replays.replaying_ingame or replay_intro == 2)
	if no_intro:
		_pending_start = false
	var replay_start = local_replay and not no_intro and game.current_tick <= 2 and _intro_for != game
	if _pending_start and not local_replay and not game.game_started:
		return
	if (_pending_start or replay_start) and bool(_option("round_start", true)) and _intro_for != game:
		_pending_start = false
		_intro_for = game
		_intro = RoundStart.new()
		_intro.connect("called", self, "_on_intro_called")
		_intro.strive = _strive_font()
		_intro.art = _strive_art()
		_intro.brief = local_replay and replay_intro == 1
		_intro.setup(_character_name(game, 1, "P1"), _character_name(game, 2, "P2"))
		# Entrances can slide the bars offscreen. Keep the overlay on the HUD root.
		_hud.get_parent().add_child(_intro)
		_intro_turn = null
		if local_replay and not _intro.brief:
			# Any entrance runs on, up to the first recorded move.
			for side in [1, 2]:
				for tick in _replays.frames[side]:
					if _intro_turn == null or tick < _intro_turn:
						_intro_turn = tick
	if not is_instance_valid(_intro):
		_release_intro_hold()
		return
	_intro.position.x = round(max(0.0, (_hud.get_viewport_rect().size.x - 640.0) * 0.5))
	if not _option("round_start", true):
		_stop_intro()
		return
	if _replays.playback:
		if not local_replay:
			_stop_intro()
		elif _intro_hold != _global.frame_advance:  # paused or resumed by hand: leave it so
			_intro_hold = false
			_stop_intro()
		elif _intro_turn != null and not _intro_hold and game.game_started and game.current_tick + 1 >= _intro_turn:
			_intro_hold = true
			_global.frame_advance = true
	else:
		if _intro_turn == null and game.is_waiting_on_player():
			_intro_turn = game.current_tick
		if _intro_turn != null and game.current_tick > _intro_turn:
			_stop_intro()


func _reset_turn_ui() -> void:
	_stop_intro()
	_fade("%NeutralLabel", "self_modulate", false)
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
	# UILayer updates modulate every frame for BUSY, NEUTRAL and combo text.
	_fade("%NeutralLabel", "self_modulate", is_instance_valid(_intro))
	_info.set_strive(_strive_font())
	_info.set_art(_strive_art())
	var banner = bool(_option("advantage", true))
	_info.show_advantage(_advantage("%AdvantageLabel",banner), _advantage("%BlockAdvantageLabel",banner), _hud._super_y)
	_info.set_drop(MOVE_DROP if _super_top else 0)
	var plates = bars_on() and bool(_option("last_moves", true))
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
