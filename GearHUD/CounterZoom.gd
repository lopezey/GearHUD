extends Node
# Big counter hits while a replay plays: a quick camera push-in, and the fighters all but
# freeze for the first half second. The game sets its zoom again every frame; this only
# multiplies it afterwards. The freeze is the game's own pause, let through one step at a
# time, so the replay itself stays the same.

const AMOUNT = 0.22
const PUSH = 0.07
const HOLD = 0.38
const EASE_BACK = 0.3
const FREEZE = 0.5
const STEP = 0.125  # seconds between the steps let through

var _game = null
var _time = -1.0
var _base = Vector2.ONE
var _applied = Vector2.ZERO
var _frozen = false
var _next_step = 0.0

onready var _global = get_node("/root/Global")


func _ready() -> void:
	process_priority = 200


# `freeze` is off where the pause belongs to someone else, such as online.
func play(game, freeze: bool) -> void:
	stop()
	_game = game
	_time = 0.0
	_applied = Vector2.ZERO
	if freeze and not _global.frame_advance:
		_frozen = true
		_next_step = STEP
		_global.frame_advance = true


func stop() -> void:
	_thaw()
	# In slow motion the game skips frames, so put its own zoom back by hand.
	if _time >= 0.0 and is_instance_valid(_game) and _game.camera.zoom == _applied:
		_game.camera.zoom = _base
	_time = -1.0


func _thaw() -> void:
	if _frozen:
		_frozen = false
		_global.frame_advance = false


func _exit_tree() -> void:
	_thaw()


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	if not is_instance_valid(_game):
		_thaw()
		_time = -1.0
		return
	var camera = _game.camera
	if camera.zoom != _applied:
		_base = camera.zoom
	_time += delta
	if _frozen:
		if not _global.frame_advance:  # resumed by hand
			_frozen = false
		elif _time >= FREEZE:
			_thaw()
		elif _time >= _next_step:
			_next_step += STEP
			_game.advance_frame_input = true
	var back = clamp((_time - PUSH - HOLD) / EASE_BACK, 0.0, 1.0)
	var push = min(_time / PUSH, 1.0) * (1.0 - smoothstep(0.0, 1.0, back))
	_applied = _base / (1.0 + AMOUNT * push)
	camera.zoom = _applied
	if back >= 1.0:
		stop()
