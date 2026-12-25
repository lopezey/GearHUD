extends Control
# Draws whatever Adapter.gd hands it. Knows nothing about the match itself.

const YELLOW = [Color("ffd415"), Color("fff23a")]
const ORANGE = [Color("ff8a1c"), Color("ffb347")]     # at 30% health or less
const DANGER_A = [Color("e82632"), Color("ff8066")]   # low-HP danger pulse
const DANGER_B = [Color("ff6e1c"), Color("ffc25c")]
const ARMOR = [Color("a9c4d6"), Color("e6f3fb")]
const SHOT_ARMOR = [Color("a98be0"), Color("d8c4ff")]
const BLUE = [Color("1d8df5"), Color("55b8ff")]
const BLUE_CHARGING = [Color("1b4a78"), Color("25649f")]
const TENSION_LOW = [Color("9e2458"), Color("d95588")]
const TENSION_READY = [Color("e02460"), Color("ff7ca8")]
const TENSION_MAX = [Color("ff9e1b"), Color("fff266")]
# With HUD art set to Strive: [at the clock, at the outer edge]
const STRIVE_HEALTH = [Color("f28e86"), Color("f7e3c4")]
const STRIVE_BURST = [Color("2394ee"), Color("1767b4")]
const STRIVE_BURST_CHARGING = [Color("a89e10"), Color("a89e10")]
const STRIVE_BURST_EMPTY = Color("382246")
const STRIVE_BURST_WORD = Color("c9b9d2")
const FRAME_DEFAULT = Color("4d5d68")
const RING_DEFAULT = Color.black
const THORN_DEFAULT = Color(0.2235, 0.2627, 0.302, 1.0)
const RING_DANGER = Color("c4182a")
const BONE = Color("f4f1e8")
const LOW_CLOCK = Color("ff4a38")
const CLOCK_FACE = Color("231c1a")
const CLOCK_NINJA = Color("3d3733")
const NINJA = preload("res://characters/stickman/sprites/idle.png")
const SUPER_BOTTOM = 274.0
# Keep the level texture and the meter clear of the raised category tips.
const ACTION_CLEARANCE = 17.0
# Flush under the burst bar, like the base game: same width, sharing its bottom edge and
# carrying on its slant. The last move drops below it.
# The Strive look: dim until a level is stored, then Strive's cream to yellow.
const STRIVE_TENSION_LOW = [Color("b8761f"), Color("d9b878")]
const STRIVE_TENSION_READY = [Color("f7c32e"), Color("fff6d2")]
const STRIVE_TENSION_MAX = [Color("ff8a1f"), Color("ffe98a")]
const SUPER_TOP = Vector2(193, 44)
const SUPER_TOP_WIDTH = 81.0
# Strive's straight bars all end level with the health bar.
const STRIVE_SUPER_TOP = Vector2(201, 42)
const BURST_AT = Vector2(197, 31)
const STRIVE_BURST_AT = Vector2(201, 30)
const LETHAL_TONES = [Color.white, Color("ffd415")]
const TRAIL_SPEED = 1.0  # share of the bar per second
const LEVEL_TEX = [
	preload("res://ui/SuperLevels/super_level1.png"),
	preload("res://ui/SuperLevels/super_level2.png"),
	preload("res://ui/SuperLevels/super_level3.png"),
	preload("res://ui/SuperLevels/super_level4.png"),
	preload("res://ui/SuperLevels/super_level5.png"),
	preload("res://ui/SuperLevels/super_level6.png"),
	preload("res://ui/SuperLevels/super_level7.png"),
	preload("res://ui/SuperLevels/super_level8.png"),
	preload("res://ui/SuperLevels/super_level9.png"),
	preload("res://ui/SuperLevels/super_level10.png"),
]
const SMUDGE_SHADER = preload("res://GearHUD/hud/NameSmudge.gdshader")
const NAME_WIDTH = 114.0
const BAR_NAME_SHADER = preload("res://GearHUD/hud/BarName.gdshader")

const Art = preload("res://GearHUD/Art.gd")
const SMALL_CLEAR = 60.0  # what the small COUNTER already leaves room for
const SmallCounter = preload("res://GearHUD/hud/SmallCounter.gd")

var _trail = {1: 1.0, 2: 1.0}
var _shown = {1: true, 2: true}
var _last_level = {1: -1, 2: -1}
var _last_name_sig = {1: null, 2: null}
var _name_mats = {}
var _smudges = {}
var _last_low = null
var _strive = null
var _strive_art = null
var _backings = []
var _bars = true
var clear_y = 0.0  # pop-ups start below this, when another mod draws the bars
var notes_y = {1: 0.0, 2: 0.0}  # and below what other mods write under the portraits
var _super_bottom = SUPER_BOTTOM
var _super_y = SUPER_BOTTOM - ACTION_CLEARANCE
var _super_top = false
var _bottom_away = 0.0
var _super_home = {}
var _lethal = {}
var _small = {}
var _burst_logos = {}
var _burst_words = {}  # shown while it fills up
var _icons = {}  # the Lethal Indicator mod's own picture
var _numbers = {}  # exact super and burst
var _pulse_t = 0.0
var _parts = {}  # what _show_player touches every frame


func _ready() -> void:
	_paint_clock()
	for side in [1, 2]:
		var half = get_node("P%d" % side)
		_parts[side] = {"thorns": []}
		for part in ["Health", "Burst", "Super", "Icons", "PortraitRing"]:
			_parts[side][part] = half.get_node(part)
		for part in ["BurstText", "HpText", "Name", "Level"]:
			_parts[side][part] = get_node("%s%d" % [part, side])
		for i in [1, 2, 3]:
			_parts[side].thorns.append(half.get_node("PortraitThorn%d" % i))
		var icons = get_node("P%d/Icons" % side)
		icons.setup(side == 2, $Ticks.get_font("font"))
		var lbl = get_node("Name%d" % side)
		# Keep the bar behind the stock portrait, but draw its text and
		# charge indicators above artwork that extends beyond the ring.
		icons.z_index = 1
		VisualServer.canvas_item_set_z_index(lbl.get_canvas_item(), 1)
		var mat = ShaderMaterial.new()
		mat.shader = BAR_NAME_SHADER
		mat.set_shader_param("flip", 1.0 if side == 2 else 0.0)
		lbl.add_font_override("font", Art.font(false, 9))
		lbl.rect_position.y = 18.0
		lbl.material = mat
		_name_mats[side] = mat
		var smudge = ColorRect.new()
		smudge.mouse_filter = MOUSE_FILTER_IGNORE
		smudge.material = ShaderMaterial.new()
		smudge.material.shader = SMUDGE_SHADER
		smudge.material.set_shader_param("flip", 1.0 if side == 2 else 0.0)
		add_child(smudge)
		move_child(smudge, lbl.get_index())
		VisualServer.canvas_item_set_z_index(smudge.get_canvas_item(), 1)
		_smudges[side] = smudge
		var sup = get_node("P%d/Super" % side)
		_super_home[side] = [sup.position.x, sup.size.x, get_node("Level%d" % side).rect_position.x]
		_lethal[side] = _lethal_label(side)
		var icon = TextureRect.new()
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		icon.visible = false
		add_child(icon)
		_icons[side] = icon
		_numbers[side] = {"super": _number_label(), "burst": _number_label()}
		_small[side] = SmallCounter.new()
		_small[side].flip = side == 2
		add_child(_small[side])


# Sits on the end of the health bar nearest the clock, where the last of the health is.
func _lethal_label(side: int) -> Label:
	var label = Label.new()
	label.name = "Lethal%d" % side
	label.text = "LETHAL!"
	label.align = Label.ALIGN_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_font_override("font", Art.font(false, 9, 1, Color.black))
	add_child(label)
	label.rect_size = Vector2(64, 14)
	label.rect_position = Vector2(216 if side == 1 else 360, 18)
	label.visible = false
	return label


# An exact number for the middle of a bar. It hangs off a node that sits on the bar.
func _number_label() -> Label:
	var spot = Node2D.new()
	add_child(spot)
	var label = Label.new()
	label.align = Label.ALIGN_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_font_override("font", Art.font(false, 9, 1, Color.black))
	spot.add_child(label)
	label.rect_size = Vector2(80, 14)
	label.rect_position = Vector2(-40, 0)
	label.visible = false
	return label


func _show_number(label: Label, text: String, at: Vector2) -> void:
	label.visible = text != ""
	if label.visible:
		if label.text != text:
			label.text = text
		label.get_parent().position = at


# With HUD art set to Strive: black Guilty Gear silhouettes, placed as in Strive: a crest whose ring is the clock, a
# torn strip hanging under each burst bar, and a gear and wing around each portrait.
# Player 2's half is the same node mirrored.
func _add_backings() -> void:
	var clock = Art.sprite("hud_clock", Vector2(218, -38))
	clock.centered = false
	add_child(clock)
	move_child(clock, 0)  # under the bars, so its spikes never cut across them
	_backings.append(clock)
	for side in [1, 2]:
		var half = get_node("P%d" % side)
		for piece in [["hud_portrait", Vector2(12, -6)], ["hud_wing", Vector2(0, -11)], ["hud_bar", Vector2(172, 31)]]:
			var s = Art.sprite(piece[0], piece[1])
			s.centered = false
			half.add_child(s)
			half.move_child(s, 0)
			_backings.append(s)
		# The logo sits on the clock end of the bar, and is never mirrored.
		var logo = Art.sprite("burst_small")
		logo.centered = false
		logo.position = Vector2(284 - logo.texture.get_width() if side == 1 else 356, 27)
		add_child_below_node(get_node("BurstText%d" % side), logo)
		_burst_logos[side] = logo
		var word = Art.sprite("burst_low", Vector2(231 if side == 1 else 382, 32), STRIVE_BURST_WORD)
		word.centered = false
		add_child_below_node(logo, word)
		_burst_words[side] = word


func _set_art(on: bool) -> void:
	if on and _backings.empty():
		_add_backings()
	for piece in _backings:
		piece.visible = on
	if not _backings.empty():
		_backings[0].visible = on and _bars  # the clock's
	# The game look has its own plain spikes around the clock and portraits.
	for part in $Clock.get_children():
		if part.name.begins_with("Thorn"):
			part.visible = not on
	for side in [1, 2]:
		for i in [1, 2, 3]:
			get_node("P%d/PortraitThorn%d" % [side, i]).visible = not on
		for bar in ["Health", "Burst", "Super"]:
			get_node("P%d/%s" % [side, bar]).set_strive(on)
		var burst = get_node("P%d/Burst" % side)
		burst.position = STRIVE_BURST_AT if on else BURST_AT
		get_node("Popup%d" % side).art = on
		_small[side].set_art(on)
		_last_level[side] = -1  # the number has its own art
	_move_super()


# Strive prints a faint G on its clock. Here it is the game's own ninja.
func _paint_clock() -> void:
	$Clock/Face.color = CLOCK_FACE
	var ninja = Sprite.new()
	ninja.texture = NINJA
	ninja.region_enabled = true
	ninja.region_rect = Rect2(17, 17, 29, 33)
	ninja.centered = false
	ninja.position = Vector2(306, 11)
	ninja.modulate = CLOCK_NINJA
	$Clock.add_child(ninja)


# Every label follows the Text font setting.
func _set_font(strive: bool) -> void:
	if strive == _strive:
		return
	_strive = strive
	Art.restyle($Seconds, strive)
	if strive:
		$Seconds.rect_position.y -= 1
	Art.restyle($Ticks, strive)
	for side in [1, 2]:
		_fit_name(side)
		Art.restyle(get_node("BurstText%d" % side), strive, 1, true)
		Art.restyle(get_node("HpText%d" % side), strive)
		Art.restyle(_lethal[side], strive)
		for key in _numbers[side]:
			Art.restyle(_numbers[side][key], strive)
		get_node("P%d/Icons" % side).set_strive(strive)
		get_node("Popup%d" % side).strive = strive
		_small[side].set_strive(strive)


# Long names use the narrower letters.
func _fit_name(side: int) -> void:
	var label = get_node("Name%d" % side)
	var strive = bool(_strive)
	Art.restyle(label, strive, 0, Art.font(true, Art.WIDE).get_string_size(label.text).x <= NAME_WIDTH)
	label.rect_size.x = NAME_WIDTH
	var wide = min(NAME_WIDTH, label.get_font("font").get_string_size(label.text).x) + 16.0
	var smudge = _smudges[side]
	smudge.rect_size = Vector2(wide, 10)
	smudge.rect_position = Vector2(70 if side == 1 else 570 - wide, 18)
	smudge.material.set_shader_param("size", smudge.rect_size)
	_last_name_sig[side] = null


# The clock. Each player's half goes with show_side().
func set_bars(on: bool) -> void:
	_bars = on
	for part in [$Clock, $Seconds, $Ticks]:
		part.visible = on
	if not _backings.empty():
		_backings[0].visible = on and bool(_strive_art)


func show_side(side: int, on: bool) -> void:
	for part in ["P%d", "Name%d", "HpText%d", "Level%d", "BurstText%d"]:
		get_node(part % side).visible = on
	_smudges[side].visible = on
	for part in [_lethal[side], _icons[side], _numbers[side].super, _numbers[side].burst]:
		part.visible = false
	if _burst_logos.has(side):
		_burst_logos[side].visible = false
		_burst_words[side].visible = false
	_shown[side] = on


func show_state(state: Dictionary, snap: bool, delta: float) -> void:
	_pulse_t = 0.0 if snap else _pulse_t + delta
	var sec_text = str(int(ceil(state.ticks / 60.0)))
	if $Seconds.text != sec_text:
		$Seconds.text = sec_text
	var tick_text = str(state.ticks)
	if $Ticks.text != tick_text:
		$Ticks.text = tick_text
	var low = state.ticks <= 600
	if low != _last_low:
		_last_low = low
		$Seconds.add_color_override("font_color", LOW_CLOCK if low else BONE)
	_set_font(state.get("strive_font", false))
	var art = state.get("strive_art", false)
	if art != _strive_art:
		_strive_art = art
		_set_art(art)
	var top = state.get("super_top", false)
	if top != _super_top:
		_super_top = top
		_move_super()
	_bottom_away = state.get("bottom_away", 0.0)
	_place_super(state, snap, delta)
	for side in [1, 2]:
		_show_player(side, state[side], snap, delta)


func _show_player(side: int, p: Dictionary, snap: bool, delta: float) -> void:
	var s = _parts[side]
	# The red section waits at the pre-combo value, then drains once the combo ends.
	if snap or p.trail >= _trail[side]:
		_trail[side] = p.trail
	else:
		_trail[side] = max(p.trail, _trail[side] - TRAIL_SPEED * delta)
	var pulse = round((0.5 + 0.5 * sin(_pulse_t * 6.0)) * 8.0) / 8.0
	var danger = p.hp > 0.0 and p.hp <= 0.25 and p.armor == 0
	var health = s.Health
	var tones = ORANGE if p.hp <= 0.3 else (STRIVE_HEALTH if _strive_art else YELLOW)
	if danger:
		tones = [DANGER_A[0].linear_interpolate(DANGER_B[0], pulse), DANGER_A[1].linear_interpolate(DANGER_B[1], pulse)]
	if p.armor > 0:
		tones = ARMOR if p.armor == 1 else SHOT_ARMOR
	health.set_tones(tones[0], tones[1])
	var hp_tone = tones[1] if _strive_art else tones[0]  # the shade under the name
	health.set_frame(FRAME_DEFAULT.linear_interpolate(Color("ff3848"), 0.45 + 0.45 * pulse) if danger else FRAME_DEFAULT)
	health.show_values(p.hp, _trail[side], p.predicted)
	var ring_col = RING_DEFAULT.linear_interpolate(RING_DANGER, 0.5 + 0.45 * pulse) if danger else RING_DEFAULT
	if s.PortraitRing.color != ring_col:
		s.PortraitRing.color = ring_col
	var thorn_col = THORN_DEFAULT.linear_interpolate(RING_DANGER, 0.5 + 0.45 * pulse) if danger else THORN_DEFAULT
	for part in s.thorns:
		if part.color != thorn_col:
			part.color = thorn_col
	tones = BLUE if p.burst_ready else BLUE_CHARGING
	if _strive_art:
		tones = STRIVE_BURST if p.burst_ready else STRIVE_BURST_CHARGING
		s.Burst.set_back(STRIVE_BURST_EMPTY)
	s.Burst.visible = p.burst_enabled
	s.Burst.set_tones(tones[0], tones[1])
	s.Burst.show_values(1.0 if p.burst_ready else p.burst)
	var sup = s.Super
	var lvl = int(clamp(p.level, 0, 9))
	if lvl >= 9:
		tones = TENSION_MAX
		sup.set_frame(FRAME_DEFAULT.linear_interpolate(Color("ffd415"), 0.55 + 0.45 * pulse))
	elif lvl >= 1:
		tones = TENSION_READY
		sup.set_frame(FRAME_DEFAULT.linear_interpolate(Color("ff5888"), 0.3 + 0.3 * pulse))
	else:
		tones = TENSION_LOW
		sup.set_frame(FRAME_DEFAULT)
	if _strive_art:
		tones = STRIVE_TENSION_LOW if lvl < 1 else (STRIVE_TENSION_MAX if lvl >= 9 and p.super >= 1.0 else STRIVE_TENSION_READY)
	sup.set_tones(tones[0], tones[1])
	sup.show_values(p.super)
	s.Icons.show_counts(p.cancels, p.cancels_max, p.air, p.air_max, p.air_bar)
	var ready = _shown[side] and p.burst_ready and p.burst_enabled
	s.BurstText.visible = ready and not _strive_art
	if _burst_logos.has(side):
		_burst_logos[side].visible = ready and _strive_art
		_burst_words[side].visible = _strive_art and _shown[side] and p.burst_enabled and not p.burst_ready and p.burst_text == ""
	var hp_lbl = s.HpText
	if hp_lbl.text != p.hp_text:
		hp_lbl.text = p.hp_text
	# The Lethal Indicator mod's picture takes the place of the word on the bar.
	var icon = _icons[side]
	icon.visible = p.lethal_icon != null and _shown[side]
	if icon.visible and icon.texture != p.lethal_icon:
		icon.texture = p.lethal_icon
		icon.rect_size = icon.texture.get_size()
		icon.rect_position = Vector2(280 - icon.rect_size.x if side == 1 else 360, 23 - ceil(icon.rect_size.y * 0.5))
	var on_bar = p.lethal and p.lethal_icon == null and not p.lethal_mod and _shown[side]
	hp_lbl.visible = _shown[side] and not on_bar and not icon.visible
	_lethal[side].visible = on_bar
	var tone = LETHAL_TONES[int(_pulse_t * 5.0) % 2]
	if on_bar and _lethal[side].get_color("font_color") != tone:
		_lethal[side].add_color_override("font_color", tone)
	var name_label = s.Name
	var up_name = p.name.to_upper()
	if name_label.text != up_name:
		name_label.text = up_name
		_fit_name(side)
	var nmat = _name_mats.get(side)
	if nmat != null:
		var edge_x = 58.0 + s.Health.size.x * (1.0 - clamp(p.hp, 0.0, 1.0)) + 1.5
		var split = (edge_x - 78.0) if side == 1 else ((640.0 - edge_x) - 448.0)
		var filled = Color(hp_tone.r * 0.44, hp_tone.g * 0.40, hp_tone.b * 0.34, 0.84)
		if _strive:  # as in Strive, a soft darker shade of the bar
			filled = Color(hp_tone.r * 0.66, hp_tone.g * 0.60, hp_tone.b * 0.5, 1.0)
		var empty = p.name_color if p.name_color != null else BONE
		var sig = [split, filled, empty]
		if sig != _last_name_sig[side]:
			_last_name_sig[side] = sig
			nmat.set_shader_param("split_x", split)
			var smudge = _smudges[side]
			smudge.material.set_shader_param("split_x", edge_x - smudge.rect_position.x if side == 1 else 640.0 - edge_x - smudge.rect_position.x)
			nmat.set_shader_param("filled_color", filled)
			nmat.set_shader_param("empty_color", empty)
	var lvl_idx = int(clamp(p.level, 0, 9))
	if _last_level[side] != lvl_idx:
		_last_level[side] = lvl_idx
		s.Level.texture = Art.level_digit(lvl_idx) if _strive_art else LEVEL_TEX[lvl_idx]
	var super_y = _super_at().y if _super_top else _super_y + _bottom_away
	s.Super.position.y = super_y
	s.Level.rect_position.y = super_y - (7 if _super_top else 9)
	var middle = sup.position.x + sup.size.x * 0.5
	_show_number(_numbers[side].super, p.super_text if _shown[side] else "", Vector2(middle if side == 1 else 640 - middle, super_y - 1))
	middle = s.Burst.position.x + s.Burst.size.x * 0.5
	_show_number(_numbers[side].burst, p.burst_text if _shown[side] and p.burst_enabled else "", Vector2(middle if side == 1 else 640 - middle, s.Burst.position.y))


func _super_at() -> Vector2:
	return STRIVE_SUPER_TOP if _strive_art else SUPER_TOP


func _move_super() -> void:
	for side in [1, 2]:
		var sup = get_node("P%d/Super" % side)
		var home = _super_home[side]
		sup.position.x = _super_at().x if _super_top else home[0]
		sup.size.x = SUPER_TOP_WIDTH if _super_top else home[1]
		sup.update()
		var level = get_node("Level%d" % side)
		var x = _super_at().x + SUPER_TOP_WIDTH - 9
		level.rect_position.x = home[2] if not _super_top else (x if side == 1 else 640 - x - level.rect_size.x)


# Super holds still above the spot where the action buttons appear, even while a turn
# plays out. Only a replay, where there are no buttons, sends it to the bottom.
func _place_super(state: Dictionary, snap: bool, delta: float) -> void:
	for side in [1, 2]:
		if state[side].panel_top >= 0:
			_super_bottom = min(_super_bottom, state[side].panel_top)
	var target = state.floor_y - 10 if state.watching else _super_bottom - ACTION_CLEARANCE
	if snap or abs(target - _super_y) < 1.5:
		_super_y = target
	else:
		_super_y = round(lerp(_super_y, target, min(1.0, delta * 16)))


func new_match() -> void:
	_super_bottom = SUPER_BOTTOM
	for side in [1, 2]:
		get_node("Popup%d" % side).clear()


# kind: "super", "burst", "parry", "punish", "reversal", "whiff" or "cancel"
func popup(side: int, kind: String, text: String = "", tag: String = "", style := 0) -> void:
	get_node("Popup%d" % side).show_kind(kind, max(max(clear_y, notes_y[side]), _small[side].bottom_y()), text, tag, style)


func small_counter(side: int, strength: float) -> void:
	get_node("Popup%d" % side).clear()
	_small[side].drop = max(0.0, max(clear_y, notes_y[side]) - SMALL_CLEAR)
	_small[side].play(strength)


func clear_small_counter(side: int) -> void:
	_small[side].stop()
