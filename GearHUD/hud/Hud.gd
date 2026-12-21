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
const FRAME_DEFAULT = Color("4d5d68")
const RING_DEFAULT = Color(0.2235, 0.2627, 0.302, 1.0)
const RING_DANGER = Color("c4182a")
const BONE = Color("f4f1e8")
const LOW_CLOCK = Color("ff4a38")
const SUPER_BOTTOM = 274.0
# Keep the level texture and the meter clear of the raised category tips.
const ACTION_CLEARANCE = 17.0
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
const BAR_NAME_SHADER = preload("res://GearHUD/hud/BarName.gdshader")
const NAME_FONT_DATA = preload("res://ui/PixeloidSans-Bold.ttf")

var _trail = {1: 1.0, 2: 1.0}
var _shown = {1: true, 2: true}
var _last_level = {1: -1, 2: -1}
var _last_name_sig = {1: null, 2: null}
var _name_mats = {}
var _last_low = null
var _super_bottom = SUPER_BOTTOM
var _super_y = SUPER_BOTTOM - ACTION_CLEARANCE
var _pulse_t = 0.0


func _ready() -> void:
	var nf = DynamicFont.new()
	nf.font_data = NAME_FONT_DATA
	nf.size = 9
	nf.outline_size = 0
	for side in [1, 2]:
		var icons = get_node("P%d/Icons" % side)
		icons.setup(side == 2, $Ticks.get_font("font"))
		var lbl = get_node("Name%d" % side)
		# Keep the bar behind the stock portrait, but draw its text and
		# charge indicators above artwork that extends beyond the ring.
		icons.z_index = 1
		VisualServer.canvas_item_set_z_index(lbl.get_canvas_item(), 1)
		lbl.add_font_override("font", nf)
		lbl.rect_position.y = 18.0
		var mat = ShaderMaterial.new()
		mat.shader = BAR_NAME_SHADER
		mat.set_shader_param("flip", 1.0 if side == 2 else 0.0)
		lbl.material = mat
		_name_mats[side] = mat


func show_side(side: int, on: bool) -> void:
	for part in ["P%d", "Name%d", "HpText%d", "Level%d", "BurstText%d"]:
		get_node(part % side).visible = on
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
	_place_super(state, snap, delta)
	for side in [1, 2]:
		_show_player(side, state[side], state.get("combo_style", 0), state.get("combo_scale", true), snap, delta)


func _show_player(side: int, p: Dictionary, combo_style: int, combo_scale: bool, snap: bool, delta: float) -> void:
	var s = get_node("P%d" % side)
	# The red section waits at the pre-combo value, then drains once the combo ends.
	if snap or p.trail >= _trail[side]:
		_trail[side] = p.trail
	else:
		_trail[side] = max(p.trail, _trail[side] - TRAIL_SPEED * delta)
	var pulse = round((0.5 + 0.5 * sin(_pulse_t * 6.0)) * 8.0) / 8.0
	var danger = p.hp > 0.0 and p.hp <= 0.25 and p.armor == 0
	var health = s.get_node("Health")
	var tones = ORANGE if p.hp <= 0.3 else YELLOW
	if danger:
		tones = [DANGER_A[0].linear_interpolate(DANGER_B[0], pulse), DANGER_A[1].linear_interpolate(DANGER_B[1], pulse)]
	if p.armor > 0:
		tones = ARMOR if p.armor == 1 else SHOT_ARMOR
	health.set_tones(tones[0], tones[1])
	var hp_tone = tones[0]
	health.set_frame(FRAME_DEFAULT.linear_interpolate(Color("ff3848"), 0.45 + 0.45 * pulse) if danger else FRAME_DEFAULT)
	health.show_values(p.hp, _trail[side], p.predicted)
	var ring_col = RING_DEFAULT.linear_interpolate(RING_DANGER, 0.5 + 0.45 * pulse) if danger else RING_DEFAULT
	for part in ["PortraitRing", "PortraitThorn1", "PortraitThorn2", "PortraitThorn3"]:
		var poly = s.get_node(part)
		if poly.color != ring_col:
			poly.color = ring_col
	tones = BLUE if p.burst_ready else BLUE_CHARGING
	s.get_node("Burst").visible = p.burst_enabled
	s.get_node("Burst").set_tones(tones[0], tones[1])
	s.get_node("Burst").show_values(1.0 if p.burst_ready else p.burst)
	var sup = s.get_node("Super")
	var lvl = int(clamp(p.level, 0, 9))
	if lvl >= 9:
		sup.set_tones(TENSION_MAX[0], TENSION_MAX[1])
		sup.set_frame(FRAME_DEFAULT.linear_interpolate(Color("ffd415"), 0.55 + 0.45 * pulse))
	elif lvl >= 1:
		sup.set_tones(TENSION_READY[0], TENSION_READY[1])
		sup.set_frame(FRAME_DEFAULT.linear_interpolate(Color("ff5888"), 0.3 + 0.3 * pulse))
	else:
		sup.set_tones(TENSION_LOW[0], TENSION_LOW[1])
		sup.set_frame(FRAME_DEFAULT)
	sup.show_values(p.super)
	s.get_node("Icons").show_counts(p.cancels, p.cancels_max, p.air, p.air_max, p.air_bar)
	get_node("BurstText%d" % side).visible = _shown[side] and p.burst_ready and p.burst_enabled
	var hp_lbl = get_node("HpText%d" % side)
	if hp_lbl.text != p.hp_text:
		hp_lbl.text = p.hp_text
	var name_label = get_node("Name%d" % side)
	var up_name = p.name.to_upper()
	if name_label.text != up_name:
		name_label.text = up_name
	var nmat = _name_mats.get(side)
	if nmat != null:
		var edge_x = 58.0 + 234.0 * (1.0 - clamp(p.hp, 0.0, 1.0)) + 1.5
		var split = (edge_x - 78.0) if side == 1 else ((640.0 - edge_x) - 448.0)
		var filled = Color(hp_tone.r * 0.44, hp_tone.g * 0.40, hp_tone.b * 0.34, 0.84)
		var empty = p.name_color if p.name_color != null else BONE
		var sig = [split, filled, empty]
		if sig != _last_name_sig[side]:
			_last_name_sig[side] = sig
			nmat.set_shader_param("split_x", split)
			nmat.set_shader_param("filled_color", filled)
			nmat.set_shader_param("empty_color", empty)
	var lvl_idx = int(clamp(p.level, 0, 9))
	if _last_level[side] != lvl_idx:
		_last_level[side] = lvl_idx
		get_node("Level%d" % side).texture = LEVEL_TEX[lvl_idx]
	get_node("Combo%d" % side).show_combo(p.combo, p.combo_damage, snap, combo_style, combo_scale, p.get("combo_dmg_text", ""))
	s.get_node("Super").position.y = _super_y
	get_node("Level%d" % side).rect_position.y = _super_y - 9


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


# kind: "super", "burst", "parry", "whiff" or "cancel"
func popup(side: int, kind: String, text: String = "", tag: String = "", style := 0) -> void:
	var c = get_node("Combo%d" % side)
	get_node("Popup%d" % side).show_kind(kind, c.bottom_y(), text, tag, style)
