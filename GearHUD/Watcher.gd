extends Node
# Spots the moments worth shouting about: counter hits, punishes, reversals, parries,
# whiffs and free cancels. Only ever reads from the match.

const Art = preload("res://GearHUD/Art.gd")
const Moment = preload("res://GearHUD/CounterMoment.tscn")
const KoMoment = preload("res://GearHUD/KoMoment.gd")
const CounterZoom = preload("res://GearHUD/CounterZoom.gd")
const BIG_DAMAGE = 100  # a counter hit this strong fills the screen, and so does any super
const DOWN = ["Knockdown", "HardKnockdown", "Getup", "WallSlam"]  # not hurt states, but not free yet
const ATTACKS = [1, 2, 3]  # the game's Attack, Special and Super move types
const REPLAY_REST = 2000  # ms between counters that get the whole show in a replay

var adapter = null

var _game = null
var _counter = null
var _ko = null
var _ko_next = []  # what the KO will say once its delay is over
var _ko_wait = 0.0
var _tick = -1
var _rest = 0
var _big_rest = 0
var _old = {}
var _mod_options = null
var _opt_page = null
var _replays = null
var _global = null
var _zoom = CounterZoom.new()
var _voices = {}  # one player per line, so they do not cut each other off


func _ready() -> void:
	_replays = get_node("/root/ReplayManager")
	_global = get_node("/root/Global")
	add_child(_zoom)
	adapter.connect("intro_called", self, "_say")
	adapter.connect("intro_cut_short", self, "_hush")


func _physics_process(delta: float) -> void:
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
		_ko_next = []
		_clear_small()
		_zoom.stop()
		_hush()
		_rested()
		_old = {}
	elif not _replays.playback:
		_zoom.stop()
	if not _ko_next.empty():
		_ko_wait -= delta
		if _ko_wait <= 0.0:
			_show_ko()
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
	_ko_next = []
	_rested()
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


func _clear_small() -> void:
	for side in [1, 2]:
		adapter.clear_small_counter(side)


# Someone watching a live match gets it through replay playback too. Leave their view alone.
func _in_replay() -> bool:
	return _replays.playback and not _is_seeking() and is_instance_valid(_game) and not _game.spectating and not get_node("/root/SteamLobby").SPECTATING


# The voice lines ship with the Strive art, as plain files the game has not imported.
func _say(line: String, volume := 0.0) -> void:
	var mode = int(_option("voice", 0))
	if not Art.available() or mode == 3 or (mode == 0 and not _strive_art()) or (mode == 2 and not _in_replay()):
		return
	if not _voices.has(line):
		var player = AudioStreamPlayer.new()
		player.bus = "Fx"
		add_child(player)
		var sound = _bytes(line + ".ogg")
		# Byte 5 marks the start of a whole file. The rest share one set of tables, stored once.
		if sound.size() > 5 and not sound[5] & 2:
			sound = _bytes("voice.head") + sound
		if not sound.empty():
			var stream = AudioStreamOGGVorbis.new()
			stream.data = sound  # before the player gets it
			player.stream = stream
		_voices[line] = player
	_voices[line].volume_db = volume
	if _voices[line].stream != null:
		_voices[line].play()


func _bytes(name: String) -> PoolByteArray:
	var file = File.new()
	if file.open("res://GearHUD/art/" + name, File.READ) != OK:
		return PoolByteArray()
	var bytes = file.get_buffer(file.get_len())
	file.close()
	return bytes


func _hush() -> void:
	for line in _voices:
		_voices[line].stop()


func _is_big(f, state) -> bool:
	var size = int(_option("counter_size", 0))
	if size != 0:
		return size == 1
	var attack = f.opponent.current_state()
	return int(_get(_get(state, "hitbox", null), "damage", 0)) >= BIG_DAMAGE or int(_get(attack, "super_level_", 0)) > 0


func _show_counter(side: int, f, state) -> void:
	var flash = clamp(float(_option("counter_flash", 100)) / 100.0, 0.0, 1.0)
	var big = _is_big(f, state)
	# A replay runs hits together, so right after one counter the next stays small and
	# quiet. A big one may still follow a light one.
	var now = OS.get_ticks_msec()
	var repeat = _in_replay() and now < (_big_rest if big else _rest)
	if not repeat:
		_rest = now + REPLAY_REST
		if big:
			_big_rest = _rest
	if big and (not repeat or int(_option("counter_size", 0)) == 1):
		adapter.clear_small_counter(side)
		_counter.strive = _strive_font()
		_counter.play(flash)
		if not repeat and _option("counter_zoom", true) and _in_replay():
			_zoom.play(_game, adapter._local_replay(_game))
	else:
		adapter.small_counter(side, flash)
	if not repeat:
		_say("counter", 0.0 if big else -7.0)


func _rested() -> void:
	_rest = 0
	_big_rest = 0


func _is_seeking() -> bool:
	return _replays.resimulating


func _can_show() -> bool:
	return adapter.active() and not _is_seeking() and not _global.ui_hidden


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
	return adapter._strive_font()


func _strive_art() -> bool:
	return adapter._strive_art()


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
	var line = "draw" if timeout else "double_ko"
	if winner != 0:
		line = {"TIME'S UP": "time_up", "PERFECT": "perfect", "SLASH!": "slash"}[word]
	_ko_next = [winner, word, banner, line]
	_ko_wait = clamp(float(_option("ko_delay", 0)), 0.0, 3.0)
	if _ko_wait <= 0.0:
		_show_ko()
	elif _get(_game, "game_end_tick", null) != null:
		# The replay starts two seconds after the hit, which is only just enough for SLASH!.
		# Hold it back by the same delay. Nothing else in the game reads this.
		_game.game_end_tick += int(ceil(_ko_wait * 60.0))


func _show_ko() -> void:
	var next = _ko_next
	_ko_next = []
	if not is_instance_valid(_ko) or not _can_show() or not _option("ko", true):
		return
	_counter.stop()
	_clear_small()
	_ko.strive = _strive_font()
	_ko.art = _strive_art()
	_ko.play(next[0], next[1], next[2])
	_hush()
	_say(next[3])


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
		"hurt": _is_hurt(f),
		"recovering": _is_recovering(f, state),
	}
	now["shaken"] = now.hurt or state.name in DOWN
	if _old.has(side):
		var old = _old[side]
		var whiffed = _whiffed(f, old, now)
		# Landing out of a hit is still part of it.
		now.shaken = now.shaken or (state.name == "Landing" and old.shaken)
		if _can_show():
			var hit_counter = now.countered and not old.countered
			if now.hurt and old.recovering and _option("punish", true) and not (hit_counter and _option("counter", true) and _is_big(f, state)):
				adapter.clear_small_counter(3 - side)
				adapter.popup(3 - side, "punish")
			elif hit_counter and _option("counter", true):
				_show_counter(3 - side, f, state)
			if now.bursts < old.bursts:
				if _option("burst", true):
					adapter.popup(side, "burst")
			elif now.feints < old.feints or (now.feinting and not old.feinting):
				if _option("cancel", true):
					adapter.popup(side, "cancel")
			elif old.shaken and not now.shaken and _is_attack(state):
				if _option("reversal", true):
					adapter.popup(side, "reversal")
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


# Every hitbox of the move is over, but its owner cannot act yet. The game calls most hits
# on that a counter too. PUNISH! takes the place of the small COUNTER!, never the big one.
func _is_recovering(f, state) -> bool:
	var hitboxes = _get(state, "all_hitbox_nodes", [])
	if hitboxes.empty() or _get(f, "state_interruptable", false) or _has_live_hitbox(state):
		return false
	for hitbox in hitboxes:
		if _get(hitbox, "start_tick", 0) >= state.current_tick:
			return false
	return true


func _is_attack(state) -> bool:
	return int(_get(state, "type", 0)) in ATTACKS and state.name != "Burst"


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
