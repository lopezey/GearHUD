extends Node
# The only file that reads the match. It turns it into a plain dictionary for Hud.gd
# and tidies the vanilla HUD out of the way. It never changes the match itself.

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
var _hud_layer = null
var _fades = {}
var _applied = false
var _custom = {1: false, 2: false}  # sides left to a fighter that brings its own HUD
var _needs_snap = true
var _game = null
var _tick = -1
var _last_move = {}
var _mod_options = null
var _hud_check = 0


func start(new_main) -> void:
	main = new_main
	_hud_layer = main.get_node("%HudLayer")
	_hud = HUD.instance()
	# First child of the vanilla HUD root: drawn under the portraits, hidden by F1.
	var root = _hud_layer.get_node("HudLayer")
	root.add_child(_hud)
	root.move_child(_hud, 0)
	_hud.visible = false
	process_priority = 100
	set_enabled(enabled)


func set_enabled(on: bool) -> void:
	enabled = on
	_needs_snap = true
	if main == null or on == _applied:
		return
	_applied = on
	_fade("%Timer", "modulate", on)
	_fade("%WinLabel", "modulate", on and _ko_enabled())
	for side in [1, 2]:
		_fade_side(side, on and not _custom[side])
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
		_hud.popup(side, kind, text, tag)


func _process(delta: float) -> void:
	var game = current_game()
	var ready = enabled and game != null
	_hud.visible = ready
	if main != null:
		_fade("%WinLabel", "modulate", enabled and _ko_enabled())
	if not ready:
		_needs_snap = true
		return
	# Match start, undo and replay seeks jump: skip the animations.
	var seeking = get_node("/root/ReplayManager").resimulating
	if game != _game:
		_hud.new_match()
	if game != _game or game.current_tick < _tick or seeking:
		_needs_snap = true
		_hud_check = 0
	_game = game
	_tick = game.current_tick
	if _hud_check <= 0:
		_hud_check = 20
		for side in [1, 2]:
			var custom = _has_own_hud(side)
			if custom != _custom[side]:
				_custom[side] = custom
				_fade_side(side, not custom)
				_hud.show_side(side, not custom)
	else:
		_hud_check -= 1
	# Some fighters slide the vanilla bars off the top for cutscenes. Go with them.
	var away = clamp(main.get_node("%P1HealthBar").rect_position.y, -100, 0)
	_hud.rect_position.y = round(away)
	_hud.modulate.a = clamp(1.0 + away / 80.0, 0.0, 1.0)
	var state = {"ticks": game.get_ticks_left(), "combo_style": _combo_style(), 1: _read(game, 1), 2: _read(game, 2)}
	# Watching a replay, or the match is over: no action buttons to sit on.
	var replays = get_node("/root/ReplayManager")
	var no_buttons = state[1].panel_top < 0 and state[2].panel_top < 0
	state.watching = no_buttons and ((replays.playback and not replays.resimulating) or game.game_finished)
	state.floor_y = min(340.0, main.get_node("%OptionsBarContainer").rect_global_position.y - 2)
	_hud.show_state(state, _needs_snap, delta)
	_needs_snap = false


func _read(game, side: int) -> Dictionary:
	var f = game.get_player(side)
	var full = float(max(1, _get(f, "MAX_HEALTH", 1)))
	var hp = max(f.get_visual_hp(), 0) / full
	var name_label = main.get_node("%%P%dUsername" % side)
	var buttons = main.get_node("%%P%dActionButtons" % side)
	var panel_top = -1.0
	if buttons.is_visible_in_tree():
		var row = buttons.get_node_or_null("%BottomRow")
		panel_top = (row if row != null else buttons).rect_global_position.y
		var last = buttons.get_node_or_null("%LastMoveTexture")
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
		"hp_text": "%d / %d" % [f.hp * 10, full * 10] if get_node("/root/Global").show_health_count else "",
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
	if not is_instance_valid(_mod_options):
		_mod_options = get_node_or_null("/root/Main/ModOptions")
	if _mod_options == null or _mod_options.menu == null:
		return default
	var menus = _mod_options.menu.menus
	if not menus.has("GearHUD"):
		return default
	return menus["GearHUD"].current_values.get(key, default)


func _ko_enabled() -> bool:
	return bool(_option("ko", true))


func _combo_style() -> int:
	return int(_option("combo_style", 1))
