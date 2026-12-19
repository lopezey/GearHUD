extends Control
# Draws whatever Adapter.gd hands it. Knows nothing about the match itself.

const YELLOW = [Color("ffd415"), Color("fff23a")]
const ORANGE = [Color("ff8a1c"), Color("ffb347")]     # at 30% health or less
const ARMOR = [Color("a9c4d6"), Color("e6f3fb")]
const SHOT_ARMOR = [Color("a98be0"), Color("d8c4ff")]
const BLUE = [Color("1d8df5"), Color("55b8ff")]
const BLUE_CHARGING = [Color("1b4a78"), Color("25649f")]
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

var _trail = {1: 1.0, 2: 1.0}
var _shown = {1: true, 2: true}
var _last_level = {1: -1, 2: -1}
var _last_name_color = {1: null, 2: null}
var _last_low = null
var _super_bottom = SUPER_BOTTOM
var _super_y = SUPER_BOTTOM - ACTION_CLEARANCE


func _ready() -> void:
	for side in [1, 2]:
		var icons = get_node("P%d/Icons" % side)
		icons.setup(side == 2, $Ticks.get_font("font"))


func show_side(side: int, on: bool) -> void:
	for part in ["P%d", "Name%d", "HpText%d", "Level%d", "BurstText%d"]:
		get_node(part % side).visible = on
	_shown[side] = on


func show_state(state: Dictionary, snap: bool, delta: float) -> void:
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
		_show_player(side, state[side], state.get("combo_style", 0), snap, delta)


func _show_player(side: int, p: Dictionary, combo_style: int, snap: bool, delta: float) -> void:
	var s = get_node("P%d" % side)
	# The red section waits at the pre-combo value, then drains once the combo ends.
	if snap or p.trail >= _trail[side]:
		_trail[side] = p.trail
	else:
		_trail[side] = max(p.trail, _trail[side] - TRAIL_SPEED * delta)
	var tones = ORANGE if p.hp <= 0.3 else YELLOW
	if p.armor > 0:
		tones = ARMOR if p.armor == 1 else SHOT_ARMOR
	s.get_node("Health").set_tones(tones[0], tones[1])
	s.get_node("Health").show_values(p.hp, _trail[side], p.predicted)
	tones = BLUE if p.burst_ready else BLUE_CHARGING
	s.get_node("Burst").visible = p.burst_enabled
	s.get_node("Burst").set_tones(tones[0], tones[1])
	s.get_node("Burst").show_values(1.0 if p.burst_ready else p.burst)
	s.get_node("Super").show_values(p.super)
	s.get_node("Icons").show_counts(p.cancels, p.cancels_max, p.air, p.air_max, p.air_bar)
	get_node("BurstText%d" % side).visible = _shown[side] and p.burst_ready and p.burst_enabled
	var hp_lbl = get_node("HpText%d" % side)
	if hp_lbl.text != p.hp_text:
		hp_lbl.text = p.hp_text
	var name_label = get_node("Name%d" % side)
	if name_label.text != p.name:
		name_label.text = p.name
	if _last_name_color[side] != p.name_color:
		_last_name_color[side] = p.name_color
		name_label.add_color_override("font_color", p.name_color)
	var lvl_idx = int(clamp(p.level, 0, 9))
	if _last_level[side] != lvl_idx:
		_last_level[side] = lvl_idx
		get_node("Level%d" % side).texture = LEVEL_TEX[lvl_idx]
	get_node("Combo%d" % side).show_combo(p.combo, p.combo_damage, snap, combo_style)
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
	get_node("Popup%d" % side).show_kind(kind, get_node("Combo%d" % side).visible, text, tag, style)
