extends Node2D
# Air options and free cancels, using the game's own icons. Spent ones stay, greyed
# out. Laid out from the clock outward; player 2 is the mirrored copy.

const AIR = preload("res://ui/HUD/air_movement.png")
const CANCEL = preload("res://ui/HUD/feint.png")
const SPENT = Color(0.28, 0.32, 0.36)
const STEP = 13
const MAX_ICONS = 4  # above this: one icon and a number

var mirrored = false
var font: Font = null
var _now = []


# `air_bar` is 0..1 for fighters with a fuel gauge, or negative for separate charges.
func show_counts(cancels: int, cancels_max: int, air: int, air_max: int, air_bar: float) -> void:
	var now = [cancels, cancels_max, air, air_max, air_bar]
	if now != _now:
		_now = now
		update()


func _draw() -> void:
	if _now.empty():
		return
	var x = _charges(CANCEL, _now[0], _now[1], 0.0) - 5
	if _now[4] >= 0.0:
		draw_rect(Rect2(x - 40, 1, 40, 8), Color("4d5d68"))
		draw_rect(Rect2(x - 39, 2, 38, 6), Color("0b0c10"))
		var w = round(36 * _now[4])
		draw_rect(Rect2(x - 2 - w, 3, w, 4), Color("f4f1e8"))
	else:
		_charges(AIR, _now[2], _now[3], x)


# Returns where the next group may start.
func _charges(icon: Texture, left: int, slots: int, x: float) -> float:
	slots = int(max(left, slots))
	if slots > MAX_ICONS:
		draw_texture(icon, Vector2(x - icon.get_width(), 0), Color.white if left > 0 else SPENT)
		var text = "x%d" % left
		var tw = font.get_string_size(text).x
		var tx = x - icon.get_width() - 2
		# Undo the mirroring for text, or player 2's numbers would read backwards.
		if mirrored:
			draw_set_transform(Vector2(tx, 0), 0, Vector2(-1, 1))
			draw_string(font, Vector2(0, 9), text)
		else:
			draw_set_transform(Vector2(tx - tw, 0), 0, Vector2.ONE)
			draw_string(font, Vector2(0, 9), text)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		return tx - tw
	for i in range(slots):
		x -= STEP
		draw_texture(icon, Vector2(x, 0), Color.white if slots - i <= left else SPENT)
	return x
