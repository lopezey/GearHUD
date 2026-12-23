extends Node
# A quick camera push-in for big counter hits while a replay plays. The game sets its
# zoom again every frame; this only multiplies it afterwards, for the picture.

const AMOUNT = 0.22
const PUSH = 0.07
const HOLD = 0.38
const EASE_BACK = 0.3

var _game = null
var _time = -1.0
var _base = Vector2.ONE
var _applied = Vector2.ZERO


func _ready() -> void:
	process_priority = 200


func play(game) -> void:
	stop()
	_game = game
	_time = 0.0
	_applied = Vector2.ZERO


func stop() -> void:
	# In slow motion the game skips frames, so put its own zoom back by hand.
	if _time >= 0.0 and is_instance_valid(_game) and _game.camera.zoom == _applied:
		_game.camera.zoom = _base
	_time = -1.0


func _process(delta: float) -> void:
	if _time < 0.0:
		return
	if not is_instance_valid(_game):
		_time = -1.0
		return
	var camera = _game.camera
	if camera.zoom != _applied:
		_base = camera.zoom
	_time += delta
	var back = clamp((_time - PUSH - HOLD) / EASE_BACK, 0.0, 1.0)
	var push = min(_time / PUSH, 1.0) * (1.0 - smoothstep(0.0, 1.0, back))
	_applied = _base / (1.0 + AMOUNT * push)
	camera.zoom = _applied
	if back >= 1.0:
		stop()
