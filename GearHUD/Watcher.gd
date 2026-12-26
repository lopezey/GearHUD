extends Node

const Art = preload("res://GearHUD/Art.gd")
const Moment = preload("res://GearHUD/CounterMoment.tscn")
const KoMoment = preload("res://GearHUD/KoMoment.gd")
const CounterZoom = preload("res://GearHUD/CounterZoom.gd")
const BIG_DAMAGE = 100
const DOWN = ["Knockdown", "HardKnockdown", "Getup", "WallSlam"]
const ATTACKS = [1, 2, 3]
const REPLAY_REST = 2000

const IMPACT = "res://ImpactFrame/FinalSlashOverlay.gd"

var adapter = null

var _game = null
var _counter = null
var _ko = null
var _ko_next = []
var _ko_wait = 0.0
var _impact_wait = 0
var _tick = -1
var _rest = 0
var _big_rest = 0
var _old = {}
var _mod_options = null
var _opt_page = null
var _replays = null
var _global = null
var _zoom = CounterZoom.new()
var _voices = {}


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
		if _impact_on() and not _impact_stays():
			_impact_wait = 0
			if _get(_game, "game_end_tick", null) != null:
				_game.game_end_tick = max(_game.game_end_tick, _game.current_tick + int(ceil(_ko_wait * 60.0)))
		elif _impact_wait > 0:
			_impact_wait -= 1
		else:
			_ko_wait -= delta
		if _ko_wait <= 0.0 and _impact_wait <= 0 and (not _impact_on() or _impact_stays()):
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


func _in_replay() -> bool:
	return _replays.playback and not _is_seeking() and is_instance_valid(_game) and not _game.spectating and not get_node("/root/SteamLobby").SPECTATING


func _say(line: String, volume := 0.0) -> void:
	var mode = int(_option("voice", 0))
	if not Art.available() or mode == 3 or (mode == 0 and not _strive_art()) or (mode == 2 and not _in_replay()):
		return
	if not _voices.has(line):
		var player = AudioStreamPlayer.new()
		player.bus = "Fx"
		add_child(player)
		var sound = _bytes(line + ".ogg")
		if sound.size() > 5 and not sound[5] & 2:
			sound = _bytes("voice.head") + sound
		if not sound.empty():
			var stream = AudioStreamOGGVorbis.new()
			stream.data = sound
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
	_impact_wait = 0
	if winner != 0 and _game.get_player(3 - winner).hp <= 0 and ResourceLoader.exists(IMPACT):
		_impact_wait = 3
	if _ko_wait <= 0.0 and _impact_wait <= 0:
		_show_ko()
	elif _ko_wait > 0.0 and _get(_game, "game_end_tick", null) != null:
		_game.game_end_tick += int(ceil(_ko_wait * 60.0))


func _impact_on() -> bool:
	if not is_instance_valid(_game):
		return false
	for child in _game.get_children():
		if child.get_script() != null and child.get_script().resource_path == IMPACT and not child.is_queued_for_deletion():
			return true
	return false


func _impact_stays() -> bool:
	var options = get_node_or_null("/root/ModLoader/ImpactFrame/Options")
	return options != null and options.has_method("get_snapshot") and bool(options.get_snapshot().get("hold_until_match_end", false))


func _show_ko() -> void:
	_ko.z_index = 3500 if _impact_on() else -5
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


func _whiffed(f, old: Dictionary, now: Dictionary) -> bool:
	var same_move = now.state == old.state and now.state_tick >= old.state_tick
	if same_move:
		now.touched = old.touched or now.touched
		if _has_live_hitbox(now.state) or (old.swinging and _has_later_hitbox(now.state)):
			now.swinging = true
			return false
	return old.swinging and not old.touched and not now.touched and not _is_hurt(f)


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


func _is_hurt_state(state) -> bool:
	return bool(_get(state, "is_hurt_state", false)) or state.name == "Grabbed"


func _get(object, property: String, default):
	var value = object.get(property) if is_instance_valid(object) else null
	return default if value == null else value
