extends Node2D
# Guilty Gear Strive-style KO (SLASH! / PERFECT / DRAW / TIME'S UP). The word and paint
# sit in the match behind the fighters. The red lines, winner tag and dimmed edges sit
# over the HUD, in a second node (`frame`) that lives on the HUD layer. TIME'S UP is laid
# out differently, as in Strive: the whole screen dims behind an upright word and rings.

const Art = preload("res://GearHUD/Art.gd")
const CutShader = preload("res://GearHUD/cut.gdshader")
const DimShader = preload("res://GearHUD/ko_dim.gdshader")

const SLAM_TIME = 0.08
const CUT_AT = 0.18
const START_SCALE = 1.45
const CENTER = Vector2(325, 170)
const RISE = 0.17          # everything climbs to the right by this much; matches bake_art.py
const LEAN = -0.19
const LINE_TOP = 118.0     # where the red lines meet the left edge of the screen
const LINE_BOTTOM = 322.0
const TAG_HEIGHT = 24.0
const MAX_WIDTH = 510.0    # widest a typed-out word may get
const RED = Color("d81b2a")
const BONE = Color("f4f1e8")
const TIME_CENTER = Vector2(320, 180)
const ART = {"SLASH!": "ko_slash", "PERFECT": "ko_perfect", "DRAW": "ko_draw"}

var strive = false         # the Guilty Gear typeface
var art = false            # the Guilty Gear words, paint and rings
var hud_root = null        # set before adding to the match
var frame = Node2D.new()
var word_text = ""
var tag_text = ""

# Visual shake must not consume the match's random sequence.
var _shake_rng = RandomNumberGenerator.new()
var _tween: SceneTreeTween
var _active = false
var _warmup = 3  # frames spent drawing the letters invisibly
var _paint = Sprite.new()
var _word = Node2D.new()
var _base = Sprite.new()
var _cut = Sprite.new()
var _typed = Node2D.new()
var _halves = [Label.new(), Label.new()]
var _dim = []
var _lines = []
var _tag = Node2D.new()
var _time = Node2D.new()
var _time_dim = Polygon2D.new()
var _time_word = Node2D.new()
var _time_art = Node2D.new()
var _time_rings = []
var _time_typed = Label.new()
var _time_tag = Label.new()


func _ready() -> void:
	z_index = -5
	for part in [_paint, _word]:
		add_child(part)
	for part in [_base, _cut, _typed]:
		_word.add_child(part)
	_typed.transform = Transform2D(Vector2(1, -RISE), Vector2(LEAN, 1), Vector2.ZERO)
	for i in range(2):
		var mat = ShaderMaterial.new()
		mat.shader = CutShader
		mat.set_shader_param("side", -1.0 if i == 0 else 1.0)
		mat.set_shader_param("slope", 0.135)
		_halves[i].material = mat
		_halves[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
		_halves[i].add_color_override("font_color", BONE)
		_typed.add_child(_halves[i])
	_build_frame()
	_paint.position = CENTER
	_paint.modulate = Art.PINK
	_paint.visible = false
	# Decode the art or draw the big letters now, almost invisibly, while the match loads.
	art = art and Art.available()
	if art:
		_load_art()
	else:
		_set_word("SLASH! PERFECT DRAW")
	_word.modulate.a = 0.01


# Only read when the art is switched on.
func _load_art() -> void:
	if _paint.texture != null:
		return
	_paint.texture = Art.tex("splatter")
	for file in ART.values() + ["ko_slash_cut", "ko_perfect_cut"]:
		Art.tex(file)
	for ring in _time_rings:
		for quarter in ring.get_children():
			quarter.texture = Art.tex("ko_time_ring")
	_time_art.get_child(0).texture = Art.tex("ko_time")
	_time_art.get_child(1).texture = Art.tex("ko_time_u")


func _build_frame() -> void:
	frame.name = "GearKoFrame"
	frame.z_index = 5
	frame.visible = false
	for shape in [[-400, _line_y(-400, LINE_TOP), _line_y(1040, LINE_TOP)], [760, _line_y(-400, LINE_BOTTOM), _line_y(1040, LINE_BOTTOM)]]:
		var p = Polygon2D.new()
		p.polygon = PoolVector2Array([Vector2(-400, shape[0]), Vector2(1040, shape[0]), Vector2(1040, shape[2]), Vector2(-400, shape[1])])
		p.material = ShaderMaterial.new()
		p.material.shader = DimShader
		frame.add_child(p)
		_dim.append(p)
	for y in [LINE_TOP, LINE_BOTTOM]:
		var l = Line2D.new()
		l.points = PoolVector2Array([Vector2(-400, _line_y(-400, y)), Vector2(1040, _line_y(1040, y))])
		l.width = 2
		l.default_color = RED
		frame.add_child(l)
		_lines.append(l)
	frame.add_child(_tag)
	_build_time()
	if is_instance_valid(hud_root):
		hud_root.add_child(frame)


func _build_time() -> void:
	_time.visible = false
	frame.add_child(_time)
	_time_dim.polygon = PoolVector2Array([Vector2(-400, 0), Vector2(1040, 0), Vector2(1040, 360), Vector2(-400, 360)])
	_time_dim.material = ShaderMaterial.new()
	_time_dim.material.shader = DimShader
	_time.add_child(_time_dim)
	for side in [-1, 1]:
		var ring = Node2D.new()
		for half in [-1, 1]:
			var quarter = Sprite.new()
			quarter.modulate = Color(1, 1, 1, 0.42)
			quarter.centered = false
			quarter.offset.y = -180
			quarter.scale = Vector2(-side, -half)
			ring.add_child(quarter)
		_time.add_child(ring)
		_time_rings.append(ring)
	_time.add_child(_time_word)
	_time_word.add_child(_time_art)
	for i in range(2):
		_time_art.add_child(Sprite.new())
	_time_word.add_child(_time_typed)
	_time.add_child(_time_tag)
	for label in [_time_typed, _time_tag]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_color_override("font_color", Color.white)


# Who won still shows, small, under the word.
func _play_time(tag: String) -> void:
	for part in [_time_art] + _time_rings:
		part.visible = art
	_time_typed.visible = not art
	if not art:
		_time_typed.add_font_override("font", Art.font(strive, 128 if strive else 90, 3))
	_time_typed.text = "" if art else "TIME'S UP"
	_time_tag.add_font_override("font", Art.font(strive, 20 if strive else 18, 2))
	_time_tag.text = tag
	for label in [_time_typed, _time_tag]:
		label.rect_size = Vector2.ZERO
		label.rect_position = -(label.get_minimum_size() * 0.5).floor()
	_time_tag.rect_position += TIME_CENTER + Vector2(0, 78)
	_time_word.position = TIME_CENTER
	_time_word.scale = Vector2.ONE * START_SCALE
	_time_tag.modulate.a = 0.0
	_time_dim.material.set_shader_param("amount", 0.0)
	_tween = create_tween()
	_tween.tween_property(_time_word, "scale", Vector2.ONE, SLAM_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_time_dim.material, "shader_param/amount", 1.0, 0.12)
	for i in range(2):
		var side = -1 if i == 0 else 1
		_time_rings[i].position = Vector2(320 + side * 560, 180)
		_tween.parallel().tween_property(_time_rings[i], "position", Vector2(320 + side * 384, 180), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_time_tag, "modulate:a", 1.0, 0.16)


func _exit_tree() -> void:
	if is_instance_valid(frame):
		frame.queue_free()


func _line_y(x: float, start: float) -> float:
	return start - x * RISE


# `winner`: 1, 2, or 0 (draw).
func play(winner: int, text: String = "SLASH!", tag: String = "") -> void:
	stop()
	_active = true
	art = art and Art.available()
	if art:
		_load_art()
	_set_word(text)
	_set_tag(winner, tag)
	visible = true
	frame.visible = true
	_follow_camera()
	var time_up = text == "TIME'S UP"
	_time.visible = time_up
	for part in [_paint, _word, _tag] + _dim + _lines:
		part.visible = not time_up
	if time_up:
		_play_time(tag)
		return
	_tag.visible = tag != ""

	var from = -1.0 if winner == 1 else (1.0 if winner == 2 else 0.0)
	var along = Vector2(1, -RISE)
	_word.modulate = Color.white
	_word.scale = Vector2.ONE * START_SCALE
	_word.position = CENTER + along * from * 120.0
	_cut.modulate = Color.white
	_cut.position = Vector2.ZERO
	_paint.visible = art
	_paint.scale = Vector2.ONE * 0.35
	_paint.modulate.a = 0.0
	_set_gap(0.0)
	_set_dim(0.0)
	_lines[0].position = along * -1100.0
	_lines[1].position = along * 1100.0
	var tag_off = along * (260.0 if winner == 2 else -260.0)
	_tag.position = tag_off

	_tween = create_tween()
	_tween.tween_property(_word, "scale", Vector2.ONE, SLAM_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_word, "position", CENTER, SLAM_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_method(self, "_shake", 1.0, 0.0, CUT_AT - SLAM_TIME)
	_tween.parallel().tween_property(_paint, "modulate:a", 1.0, 0.03)
	_tween.parallel().tween_property(_paint, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# The cut: pieces flash pink and jolt, the lines sweep across, the edges fall away.
	_tween.tween_property(_cut, "modulate", Art.PINK, 0.03)
	_tween.parallel().tween_method(self, "_jolt", 1.0, 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(self, "_set_gap", 0.0, 3.5, 0.04)
	_tween.parallel().tween_method(self, "_set_dim", 0.0, 1.0, 0.12)
	for l in _lines:
		_tween.parallel().tween_property(l, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_tag, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func stop() -> void:
	_active = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false
	frame.visible = false


func set_shown(on: bool) -> void:
	if _active:
		visible = on
		frame.visible = on


func _process(_delta: float) -> void:
	if _warmup > 0:
		_warmup -= 1
		if _warmup == 0 and not _active:
			visible = false
	if visible:
		_follow_camera()


# Cancel the camera, so the word stays put on screen while living behind the fighters.
func _follow_camera() -> void:
	var viewport = get_viewport()
	var side = Vector2(round(max(0.0, (viewport.get_visible_rect().size.x - 640.0) * 0.5)), 0)
	global_transform = viewport.canvas_transform.affine_inverse() * Transform2D(0.0, side)
	frame.position = side


# SLASH!, PERFECT and DRAW have their own art. Anything else, and every word in the
# game look, is typed out and tilted to match.
func _set_word(text: String) -> void:
	word_text = text
	var file = ART.get(text, "") if art else ""
	_typed.visible = file == ""
	_base.visible = file != ""
	_cut.visible = file in ["ko_slash", "ko_perfect"]
	if file != "":
		_base.texture = Art.tex(file)
		if _cut.visible:
			_cut.texture = Art.tex(file + "_cut")
		return
	var font = Art.font(strive, 128 if strive else 108, 2)
	var tall = 1.0 if strive else 1.25
	var size = font.get_string_size(text)
	var fit = min(1.0, MAX_WIDTH / size.x)
	for half in _halves:
		half.add_font_override("font", font)
		half.text = text
		half.rect_size = Vector2.ZERO
		half.rect_scale = Vector2(fit, fit * tall)
		half.rect_position = -size * half.rect_scale * 0.5
		half.material.set_shader_param("start", size.y * 0.5 + size.x * 0.0675)


func _set_tag(winner: int, text: String) -> void:
	tag_text = text
	for old in _tag.get_children():
		_tag.remove_child(old)
		old.queue_free()
	_tag.visible = text != ""
	if text == "":
		return
	var font = Art.font(strive, 20 if strive else 18, 0 if strive else 2)
	var size = font.get_string_size(text)
	var width = size.x + 44.0
	# Player 1 and draws hang on the top line at the left, player 2 under the bottom line at the right.
	var right = winner == 2
	var y = LINE_BOTTOM if right else LINE_TOP - TAG_HEIGHT
	var x0 = 640.0 - width if right else -400.0
	var x1 = 1040.0 if right else width
	var slant = 10.0
	var band = Polygon2D.new()
	band.color = RED
	band.polygon = PoolVector2Array([
		Vector2(x0 - (slant if right else 0.0), _line_y(x0, y)), Vector2(x1 - (0.0 if right else slant), _line_y(x1, y)),
		Vector2(x1, _line_y(x1, y + TAG_HEIGHT)), Vector2(x0, _line_y(x0, y + TAG_HEIGHT))])
	_tag.add_child(band)
	var tilt = Node2D.new()
	var text_x = 640.0 - size.x - 16.0 if right else 18.0
	tilt.transform = Transform2D(Vector2(1, -RISE), Vector2(0, 1), Vector2(text_x, _line_y(text_x, y + (TAG_HEIGHT - size.y) * 0.5)))
	_tag.add_child(tilt)
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_font_override("font", font)
	label.add_color_override("font_color", Color.white)
	label.text = text
	tilt.add_child(label)


func _shake(amount: float) -> void:
	_word.position = CENTER + Vector2(round(_shake_rng.randf_range(-5, 5) * amount), 0)


func _jolt(amount: float) -> void:
	_cut.position = Vector2(-9, 12) * amount


func _set_gap(width: float) -> void:
	for half in _halves:
		half.material.set_shader_param("gap", width)


func _set_dim(amount: float) -> void:
	for p in _dim:
		p.material.set_shader_param("amount", amount)
