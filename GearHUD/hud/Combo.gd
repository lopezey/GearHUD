extends Node2D
# Oversized hit counter in two switchable styles (Mod Options -> Combo counter style):
#   0 = Classic: game's hand-drawn numbers with slashed red/yellow bands
#   1 = Strive: translucent game combo sprites scaling from compact (2) to colossal (99),
#       backed by 7 slantedcentered waveform bars (middle bar #4 taller & cream-gold),
#       with "Beat" stamping across the bottom when the combo finishes.

const RED = Color("c4182a")
const YELLOW = Color("ffd415")
const TOP = 92.0
const DIGIT = 60.0
const DIGIT_GAP = 2.0  # between Strive numerals, times their scale
const HEAT = [[0, Color.white], [8, Color("ffe96b")], [15, Color("ffbb3d")]]
const ONES = ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
	"thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
const DIGIT_WORDS = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
const Art = preload("res://GearHUD/Art.gd")
const DigitShader = preload("res://GearHUD/hud/ComboDigit.gdshader")

export var flip = false
export var slam_scale = 1.25
export var linger = 0.75

var _hits = 0
var _damage = 0
var _dmg_text = ""
var _style = 0
var _alive = false
var _vis_t = 0.0
var _pulse = 0.0
var _vis_bars = []
var _beat_node: Label = null
var _slam: SceneTreeTween
var _swipe: SceneTreeTween
var _leave: SceneTreeTween

var _beat_scale = 1.0
var _bottom_y = 150.0
var _allow_scale = true
var _strive_font = false
var _strive_art = false
var _digit_mat = ShaderMaterial.new()
var _look_changed = false

onready var _pixel_big = $Word.get_font("font")
onready var _pixel_small = $Damage.get_font("font")
onready var _big_font = _pixel_big

func bottom_y() -> float:
	return _bottom_y if visible else 0.0


func _init() -> void:
	_digit_mat.shader = DigitShader


func set_strive(on: bool) -> void:
	_look_changed = _look_changed or on != _strive_font
	_strive_font = on
	_big_font = Art.small(on, _pixel_big)
	$Damage.add_font_override("font", Art.small(on, _pixel_small, -1, true))


func _ready() -> void:
	visible = false


func set_art(on: bool) -> void:
	_look_changed = _look_changed or on != _strive_art
	_strive_art = on


func show_combo(hits: int, damage: int, snap := false, style := 1, allow_scale := true, dmg_text := "") -> void:
	if hits < 2:
		if snap:
			_stop([_slam, _swipe, _leave])
			_alive = false
			visible = false
		elif _alive:
			_alive = false
			_finish()
		return
	var style_changed = style != _style or allow_scale != _allow_scale or _look_changed
	var hit = hits != _hits or not _alive or style_changed
	var next_txt = dmg_text.strip_edges()
	if next_txt == "":
		next_txt = "%d DMG" % damage
	if not hit and damage == _damage and next_txt == _dmg_text:
		return
	var fresh = not _alive
	_hits = hits
	_damage = damage
	_dmg_text = next_txt
	_style = style
	_allow_scale = allow_scale
	_look_changed = false
	_layout(hit)
	if fresh:
		_alive = true
		_stop([_leave])
		visible = true
		modulate.a = 1.0
		scale = Vector2.ONE
		position = Vector2.ZERO
	elif _beat_node != null:
		_beat_node.visible = false
	if snap:
		_stop([_slam, _swipe])
		$Digits.scale = Vector2.ONE
		$Bands.position.x = 0
		return
	if (fresh or style_changed) and _style == 0:
		_stop([_swipe])
		$Bands.position.x = 190 if flip else -190
		_swipe = create_tween()
		_swipe.tween_property($Bands, "position:x", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		$Bands.position.x = 0
	if hit:
		_pulse = 1.0
		_stop([_slam])
		var s0 = 1.15 if (_style == 1 and _hits >= 20) else slam_scale
		$Digits.scale = Vector2(s0, s0)
		_slam = create_tween()
		_slam.tween_property($Digits, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not visible or _style != 1 or _vis_bars.empty():
		return
	_vis_t += delta
	_pulse = max(0.0, _pulse - delta * 3.0)
	_update_visualizer()


# The final count stamps "Beat" in Strive mode, swells for a moment, then fades out.
func _finish() -> void:
	_stop([_leave])
	if _style == 1 and is_instance_valid(_beat_node):
		_beat_node.visible = true
		_beat_node.rect_scale = Vector2(_beat_scale * 1.25, _beat_scale * 1.25)
	_leave = create_tween()
	if _style == 1 and is_instance_valid(_beat_node):
		_leave.tween_property(_beat_node, "rect_scale", Vector2(_beat_scale, _beat_scale), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_leave.tween_interval(linger)
	_leave.tween_property($Digits, "scale", Vector2(1.15 if _style == 1 else 1.35, 1.15 if _style == 1 else 1.35), 0.12)
	_leave.parallel().tween_property(self, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_leave.tween_callback(self, "hide")


func _stop(tweens: Array) -> void:
	for t in tweens:
		if t != null and t.is_valid():
			t.kill()


func _word() -> String:
	if _hits < 20:
		return ONES[_hits]
	if _hits < 100:
		return TENS[_hits / 10] + ("" if _hits % 10 == 0 else "-" + ONES[_hits % 10])
	return "hits"


func _strive_word() -> String:
	if _hits < 10:
		return DIGIT_WORDS[_hits]
	if _hits <= 35:
		var parts = []
		for ch in str(_hits):
			parts.append(DIGIT_WORDS[int(ch)])
		return PoolStringArray(parts).join(" ")
	return ""


func _heat() -> Color:
	var heat = HEAT[0][1]
	for step in HEAT:
		if _hits >= step[0]:
			heat = step[1]
	return heat


func _layout(new_number: bool) -> void:
	if _style == 1:
		_layout_strive(new_number)
	else:
		_layout_classic(new_number)


func _layout_classic(new_number: bool) -> void:
	_beat_node = null
	var text = str(_hits)
	var wide = DIGIT * text.length() + 4
	var left = 640 - 20 - wide if flip else 20.0
	$Word.visible = true
	$Word.modulate = Color.white
	$Damage.visible = true
	$Damage.align = Label.ALIGN_RIGHT if flip else Label.ALIGN_LEFT
	$Damage.text = _dmg_text
	$Damage.rect_size = Vector2.ZERO
	var dsz = $Damage.get_minimum_size()
	$Damage.rect_position = Vector2(left - 10 - dsz.x if flip else left + wide + 6, TOP + 50)
	_bottom_y = max(TOP + 48.0, $Damage.rect_position.y + dsz.y + 4.0)
	if not new_number:
		return
	for old in $Digits.get_children():
		$Digits.remove_child(old)
		old.queue_free()
	for old in $Bands.get_children():
		$Bands.remove_child(old)
		old.queue_free()
	_vis_bars.clear()
	var heat = _heat()
	$Digits.position = Vector2(left + wide / 2, TOP + 38)
	for i in range(text.length()):
		var s = Sprite.new()
		s.texture = load("res://ui/ComboLevels/combo_level%d.png" % (int(text[i]) + 1))
		s.centered = false
		s.scale = Vector2(2, 2)
		s.position = Vector2(DIGIT * i - wide / 2, -38)
		s.modulate = heat
		$Digits.add_child(s)
	$Word.text = _word()
	$Word.add_font_override("font", _big_font)
	if $Word.get_minimum_size().x > 78:
		$Word.add_font_override("font", $Damage.get_font("font"))
	$Word.rect_size = Vector2.ZERO
	$Word.rect_position = Vector2(left - 2 - $Word.get_minimum_size().x if flip else left + wide - 2, TOP + (6 if $Word.get_font("font") == _big_font else 16))
	var end = 20 + wide + max(60, $Word.get_minimum_size().x + 6)
	var at = TOP + 30
	_bottom_y = max(at + 18.0, $Damage.rect_position.y + $Damage.get_minimum_size().y + 4.0)
	for b in [[-40, 2, RED], [6, 12, RED], [16, 20 + wide - 8, RED], [20 + wide - 4, 20 + wide + 8, YELLOW], [20 + wide + 12, end, RED], [end + 4, end + 10, RED]]:
		var p = Polygon2D.new()
		var pts = [Vector2(b[0], at), Vector2(b[1], at), Vector2(b[1] + 12, at + 18), Vector2(b[0] + 12, at + 18)]
		for i in range(4):
			if flip:
				pts[i].x = 640 - pts[i].x
		p.polygon = PoolVector2Array(pts)
		p.color = b[2]
		$Bands.add_child(p)


# Strive style:
# - Translucent game combo sprites growing from compact (sc=1.85 at 2 hits) up to
#   colossal arena-spanning (sc=6.2 at 70-99+ hits), tucked behind the HUD bars.
# - 7 parallel `\` slanted waveform bars arranged horizontally along a centerline
#   across the lower-middle of the digits, expanding symmetrically up-left & down-right,
#   with middle bar #4 noticeably taller & warm cream-gold and 3 coral-red bars each side.
# - Fixed compact spelled-out word on the upper shoulder (hidden on 36+ hits like Strive),
#   and big black-with-gold-outline "Beat" stamping across the bottom when the combo ends.
func _layout_strive(new_number: bool) -> void:
	var text = str(_hits)
	var growth = pow(clamp(float(_hits - 2) / 65.0, 0.0, 1.0), 0.68) if _allow_scale else 0.0
	var sc = lerp(1.85, 6.2, growth)
	if text.length() >= 3:
		sc = min(sc, 4.4)
	var digit_w = 29.0 * sc
	var nwide = digit_w * text.length()
	var nhigh = 38.0 * sc
	# The Strive numerals vary in width. Only the last one has its name cut into it.
	var art = []
	if _strive_art:
		nwide = -DIGIT_GAP * sc
		for i in range(text.length()):
			var t = Art.tex(("num_word%s" if i == text.length() - 1 else "num%s") % text[i])
			art.append(t)
			nwide += t.get_width() * nhigh / t.get_height() + DIGIT_GAP * sc
	var margin = lerp(32.0, 14.0, growth)
	var top_y = lerp(80.0, 30.0, growth)

	$Word.visible = false
	$Damage.visible = true
	$Damage.align = Label.ALIGN_RIGHT if flip else Label.ALIGN_LEFT
	$Damage.text = _dmg_text
	$Damage.rect_size = Vector2.ZERO
	var dsz = $Damage.get_minimum_size()
	var dmg_y = min(top_y + nhigh + 4.0, 194.0)
	var dmg_x = (640.0 - margin - dsz.x) if flip else margin
	$Damage.rect_position = Vector2(clamp(dmg_x, 8.0, 632.0 - dsz.x), dmg_y)
	_bottom_y = max(_bottom_y, dmg_y + dsz.y + 2.0)

	if not new_number:
		return
	for old in $Digits.get_children():
		$Digits.remove_child(old)
		old.queue_free()
	for old in $Bands.get_children():
		$Bands.remove_child(old)
		old.queue_free()
	_vis_bars.clear()

	var cx = (640.0 - margin - nwide * 0.5) if flip else (margin + nwide * 0.5)
	var cy = top_y + nhigh * 0.5
	$Digits.position = Vector2(cx, cy)
	var alpha = lerp(0.44, 0.36, growth)
	var pen = -nwide * 0.5
	for i in range(text.length()):
		var s = Sprite.new()
		s.centered = false
		s.position = Vector2(pen, -nhigh * 0.5)
		if _strive_art:
			s.texture = art[i]
			s.material = _digit_mat
			s.scale = Vector2.ONE * nhigh / art[i].get_height()
			s.modulate.a = lerp(0.95, 0.6, growth)
			pen += art[i].get_width() * s.scale.x + DIGIT_GAP * sc
		else:
			s.texture = load("res://ui/ComboLevels/combo_level%d.png" % (int(text[i]) + 1))
			s.scale = Vector2(sc, sc)
			s.modulate.a = alpha
			pen += digit_w
		$Digits.add_child(s)

	# "Beat" label: reuses one cached 36px font and scales cleanly (zero mid-hit font rebuilds).
	_beat_scale = lerp(0.75, 1.75, growth)
	_beat_node = Label.new()
	_beat_node.visible = false
	_beat_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beat_node.add_font_override("font", Art.font(_strive_font, 44 if _strive_font else 36, 2, Color("ffe678")))
	_beat_node.add_color_override("font_color", Color("0a0b0e"))
	_beat_node.text = "Beat"
	_beat_node.rect_size = Vector2.ZERO
	var bsz = _beat_node.get_minimum_size()
	_beat_node.rect_pivot_offset = bsz * 0.5
	_beat_node.rect_scale = Vector2(_beat_scale, _beat_scale)
	_beat_node.rect_position = Vector2(-bsz.x * 0.5, nhigh * 0.5 - bsz.y * _beat_scale * 0.65)
	$Digits.add_child(_beat_node)
	var beat_bot = cy + nhigh * 0.5 + bsz.y * _beat_scale * 0.35
	_bottom_y = max(beat_bot, $Damage.rect_position.y + $Damage.get_minimum_size().y + 2.0)

	# 7 parallel `\` slanted waveform bars built once as unit quads and animated via Transform2D
	# (zero per-frame PoolVector2Array allocation or polygon re-triangulation).
	var axis_y = top_y + nhigh * 0.66
	var span = max(nwide * 1.08, 76.0)
	var step = span / 7.0
	var base_bar_w = clamp(step * 0.56, 6.0, 32.0)
	var base_half_h = clamp(nhigh * 0.20, 14.0, 48.0)
	var envelopes = [0.52, 0.78, 0.95, 2.05, 0.95, 0.78, 0.52]
	var speeds = [9.5, 12.2, 10.8, 13.6, 11.4, 12.8, 9.9]
	var phases = [0.0, 1.3, 2.5, 0.6, 1.9, 3.1, 0.8]
	var start_cx = cx - step * 3.0

	for i in range(7):
		var is_mid = (i == 3)
		var hw = base_bar_w * (0.61 if is_mid else 0.5)
		var bar_cx = start_cx + float(i) * step
		var p = Polygon2D.new()
		p.color = Color(0.96, 0.88, 0.64, 0.46) if is_mid else Color(0.84, 0.20, 0.25, 0.40)
		p.polygon = PoolVector2Array([Vector2(-hw, -1.0), Vector2(hw, -1.0), Vector2(hw, 1.0), Vector2(-hw, 1.0)])
		$Bands.add_child(p)
		_vis_bars.append({
			"node": p,
			"cx": bar_cx,
			"cy": axis_y,
			"max_h": base_half_h * envelopes[i],
			"speed": speeds[i],
			"phase": phases[i],
		})
	_update_visualizer()


func _update_visualizer() -> void:
	# Tilt `\` from top-left to bottom-right (~32 deg off vertical -> dx = dy * 0.62), mirrored for P2.
	var tilt = -0.62 if flip else 0.62
	var kick = 1.0 + _pulse * 0.42
	for b in _vis_bars:
		var wave = 0.5 + 0.5 * sin(_vis_t * b.speed + b.phase)
		var hh = max(4.0, round(b.max_h * (0.42 + 0.58 * wave) * kick))
		b.node.transform = Transform2D(Vector2(1.0, 0.0), Vector2(tilt * hh, hh), Vector2(b.cx, b.cy))
