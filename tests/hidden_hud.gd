# Some fighters clear the screen for a cutscene: the top of the HUD slides up, the bottom slides
# down. The super meter sits at the bottom, so it has to leave with the bottom, not cross the match.
const TOP = ["%P1Portrait", "%P2Portrait", "%P1HealthBar", "%P2HealthBar", "%Timer"]

func _slide(top, bottom, active):
	for path in TOP:
		var n = main.get_node(path)
		n.rect_position.y = lerp(n.rect_position.y, top, 0.25)
	main.get_node("%BottomBar").rect_position.y = lerp(main.get_node("%BottomBar").rect_position.y, bottom, 0.25)
	main.get_node("%ActivePlayer").rect_position.y = lerp(main.get_node("%ActivePlayer").rect_position.y, active, 0.25)

func _meter_y():
	return main.get_node("HudLayer/HudLayer/GearHud/P1/Super").global_position.y

func run():
	yield(boot(), "completed")
	yield(sec(0.5), "timeout")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var rest = [main.get_node("%BottomBar").rect_position.y, main.get_node("%ActivePlayer").rect_position.y]
	var start = _meter_y()
	var highest = start
	yield(shot("hidden_0"), "completed")
	for i in range(30):
		_slide(-100, 400, 250)
		yield(get_tree(), "idle_frame")
		yield(get_tree(), "idle_frame")
		highest = min(highest, _meter_y())
		if i == 4:
			yield(shot("hidden_1"), "completed")
	yield(shot("hidden_2"), "completed")
	var gone = hud.modulate.a == 0 or not hud.visible
	for i in range(40):
		_slide(0, rest[0], rest[1])
		yield(get_tree(), "idle_frame")
	yield(sec(0.5), "timeout")
	yield(shot("hidden_3"), "completed")
	print("CHK meter start ", start, " highest while leaving ", highest, " gone ", gone, " back ", _meter_y())
	var good = highest >= start and gone and abs(_meter_y() - start) <= 1
	print("CHK hidden hud ", "PASS" if good else "FAIL")
	get_tree().quit(0 if good else 1)
