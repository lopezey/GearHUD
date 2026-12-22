extends Node
# Spots the moments worth shouting about: counter hits, parries, whiffs and free
# cancels. Only ever reads from the match.

const Art = preload("res://GearHUD/Art.gd")
const Moment = preload("res://GearHUD/CounterMoment.tscn")
const KoMoment = preload("res://GearHUD/KoMoment.gd")

var adapter = null

var _game = null
var _counter = null
var _ko = null
var _tick = -1
var _old = {}
var _mod_options = null
var _opt_page = null
var _replays = null
var _global = null


func _ready() -> void:
	_replays = get_node("/root/ReplayManager")
	_global = get_node("/root/Global")


func _physics_process(_delta: float) -> void:
	var game = adapter.current_game()
	if game == null:
		return
	if game != _game:
		_attach(game)
	# Undo and replay seeks jump the clock: forget the past instead of reacting to it.
	if _is_seeking() or game.current_tick < _tick:
		if is_instance_valid(_counter):
			_counter.stop()
		if is_instance_valid(_ko):
			_ko.stop()
		_old = {}
	if is_instance_valid(_ko):
		_ko.set_shown(_can_show() and _option("ko", true))
	if game.current_tick == _tick and not _old.empty():
		return
	_tick = game.current_tick
	for side in [1, 2]:
		_watch(side, game.get_player(side))


func _attach(game) -> void:
	_game = game
	_tick = game.current_tick
	_old = {}
	# KO and COUNTER! live inside the match: above any stage background, behind the fighters.
	# Keep _counter at index 0 so existing tests inspecting child 0 keep working.
	_ko = KoMoment.new()
	_ko.strive = _strive_font()
	_ko.art = _strive_art()
	_ko.hud_root = adapter.hud_root()
	game.add_child(_ko)
	game.move_child(_ko, 0)
	_counter = Moment.instance()
	_counter.strive = _strive_font()
	game.add_child(_counter)
	game.move_child(_counter, 0)
	if game.has_signal("game_won"):
		game.connect("game_won", self, "_on_game_won")
	for side in [1, 2]:
		var f = game.get_player(side)
		if f.has_signal("parried"):
			f.connect("parried", self, "_on_parried", [side])
		if f.has_signal("super_started"):
			f.connect("super_started", self, "_on_super_started", [side])


func _is_seeking() -> bool:
	return _replays.resimulating


func _can_show() -> bool:
	return adapter.enabled and not _is_seeking() and not _global.ui_hidden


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


func _strive_font() -> bool:
	return int(_option("text_font", 0)) == 1 and Art.available()


func _strive_art() -> bool:
	return int(_option("hud_art", 0)) == 1 and Art.available()


func _on_parried(side: int) -> void:
	if _can_show() and _option("parry", true):
		adapter.popup(side, "parry")


func _on_super_started(_ticks, side: int) -> void:
	if not _can_show() or not _option("super", true):
		return
	var f = _game.get_player(side)
	var state = f.current_state()
	if not is_instance_valid(state):
		return
	var title = str(_get(state, "title", "")).strip_edges()
	if title == "":
		title = str(state.name).strip_edges()
	var move_name = title.to_upper() if title != "" else "SUPER!"
	var lvl = int(_get(state, "super_level", _get(state, "super_level_", 1)))
	var tag = "LV.%d SUPER" % lvl if lvl > 1 else "SUPER"
	adapter.popup(side, "super", move_name, tag)


func _on_game_won(winner: int) -> void:
	if not _can_show() or not _option("ko", true):
		return
	_counter.stop()
	var p1 = _game.get_player(1)
	var p2 = _game.get_player(2)
	var timeout = _game.get_ticks_left() <= 0 and p1.hp > 0 and p2.hp > 0
	var word = "SLASH!"
	var banner = "PLAYER %d WIN" % winner
	if winner == 0:
		word = "DRAW"
		banner = "TIME'S UP" if timeout else "DOUBLE K.O."
	elif timeout:
		word = "TIME'S UP"
	else:
		var w = _game.get_player(winner)
		var l = _game.get_player(3 - winner)
		if w.hp >= _get(w, "MAX_HEALTH", 1) and l.hp <= 0:
			word = "PERFECT"
	_ko.strive = _strive_font()
	_ko.art = _strive_art()
	_ko.play(winner, word, banner)


func _watch(side: int, f) -> void:
	var state = f.current_state()
	# Not there yet while a match is being set up. The game closes without a message when
	# a script calls a method on nothing, so check first.
	if not is_instance_valid(state) or not is_instance_valid(f.opponent):
		_old.erase(side)
		return
	var now = {
		"countered": _is_hurt(f) and bool(_get(state, "counter", false)),
		"bursts": int(_get(f, "bursts_available", 0)),
		"feints": int(_get(f, "feints", 0)),
		"feinting": bool(_get(f, "feinting", false)),
		"state": state,
		"state_tick": state.current_tick,
		"swinging": false,
		"touched": _touched(f, state),
	}
	if _old.has(side):
		var old = _old[side]
		var whiffed = _whiffed(f, old, now)
		if _can_show():
			if now.countered and not old.countered and _option("counter", true):
				var flash = clamp(float(_option("counter_flash", 100)) / 100.0, 0.0, 1.0)
				_counter.strive = _strive_font()
				_counter.play(3 - side, flash)
			if now.bursts < old.bursts:
				if _option("burst", true):
					adapter.popup(side, "burst")
			elif now.feints < old.feints or (now.feinting and not old.feinting):
				if _option("cancel", true):
					adapter.popup(side, "cancel")
			elif whiffed:
				if _option("whiff", true):
					adapter.popup(side, "whiff")
	_old[side] = now
	if f.visible_combo_count >= 2:
		_counter.leave()


# A whiff is an attack whose last active hitbox has ended without touching anything.
func _whiffed(f, old: Dictionary, now: Dictionary) -> bool:
	var same_move = now.state == old.state and now.state_tick >= old.state_tick
	if same_move:
		now.touched = old.touched or now.touched
		if _has_live_hitbox(now.state) or (old.swinging and _has_later_hitbox(now.state)):
			now.swinging = true
			return false
	return old.swinging and not old.touched and not now.touched and not _is_hurt(f)


func _has_live_hitbox(state) -> bool:
	return bool(_get(state, "has_hitboxes", false)) and not _is_hurt_state(state) and not state.get_active_hitboxes().empty()


func _has_later_hitbox(state) -> bool:
	for hitbox in _get(state, "all_hitbox_nodes", []):
		if _get(hitbox, "start_tick", 0) > state.current_tick:
			return true
	return false


# Hits, blocks, parries and clashes are all flagged in different places.
func _touched(f, state) -> bool:
	return bool(
		_get(state, "hit_anything", false)
		or _get(state, "character_state_was_blocked", false)
		or _get(f, "got_parried", false)
		or _get(f, "got_blocked", false)
		or _get(f, "clashing", false)
		or _is_hurt(f.opponent)
	)


func _is_hurt(f) -> bool:
	var state = f.current_state()
	return is_instance_valid(state) and _is_hurt_state(state)


# The game does not count being grabbed as hurt, but it is not a miss either.
func _is_hurt_state(state) -> bool:
	return bool(_get(state, "is_hurt_state", false)) or state.name == "Grabbed"


# Modded fighters may lack or rename a property.
func _get(object, property: String, default):
	var value = object.get(property) if is_instance_valid(object) else null
	return default if value == null else value
