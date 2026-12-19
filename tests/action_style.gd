# Test both live styles using the original buttons in the private game copy.
func _set_style(page, value):
	page.set_option("action_style", value)
	page.refresh_values()

func _check(row, tag):
	var turns = row.get_node("%TurnButtons")
	var lock = turns.get_node("SelectButton")
	var label = row.button_category_containers["Attack"].get_node("VBoxContainer/CenterContainer/Label")
	print("CHK ", tag, " picked=",row.current_action, " flip_disabled=",turns.get_node("ReverseButton").disabled, " decorated=", lock.has_node("GearActionFace"),
		" alpha=", lock.self_modulate.a, " category=", label.text,
		" label_alpha=", label.self_modulate.a, " flip=", turns.get_node("ReverseButton").pressed)

# Use Godot's toggle signal path without relying on OS mouse focus.
func _toggle(btn):
	if not btn.disabled:
		btn.pressed = not btn.pressed
	yield(sec(0.2), "timeout")

func run():
	yield(sec(2), "timeout")
	yield(boot("Ninja","Cowboy",{"char_distance":20,"starting_meter":"3.0"}),"completed")
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	print("CHK default=2 | ",page.current_values.get("action_style"))
	_set_style(page, 0)
	yield(sec(0.15), "timeout")
	var row = main.get_node("%P1ActionButtons")
	_check(row,"initial")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	for side in [1,2]:
		var level = hud.get_node("Level%d" % side).get_global_rect()
		var controls = main.get_node("%%P%dActionButtons" % side).get_node("%TurnButtons")
		print("CHK level clearance ", side, " gap=", controls.rect_global_position.y - 2 - level.end.y)
	yield(shot("gear_idle"),"completed")
	var attack = row.button_category_containers["Attack"]
	for btn in attack.category_buttons:
		if btn.is_visible_in_tree() and not btn.get_disabled():
			yield(_toggle(btn.get_node("Button")),"completed")
			break
	_check(row,"selected")
	yield(_toggle(row.get_node("%FeintButton")), "completed")
	yield(shot("gear_active"),"completed")
	_set_style(page,1)
	yield(sec(0.2),"timeout")
	yield(_toggle(row.get_node("%ReverseButton")),"completed")
	_check(row,"roman")
	yield(shot("roman_active"),"completed")
	yield(key(KEY_F2),"completed")
	yield(sec(0.1),"timeout")
	_check(row,"vanilla")
	yield(shot("original"),"completed")
	yield(key(KEY_F2),"completed")
	yield(sec(0.1),"timeout")
	_check(row,"restored")
	_set_style(page,0)
	yield(sec(0.1),"timeout")
	_check(row,"gear")
	yield(shot("gear_restored"),"completed")
	var image = get_viewport().get_texture().get_data()
	image.flip_y()
	var detail = image.get_rect(Rect2(0, 228, 640, 118))
	detail.resize(1280, 236, Image.INTERPOLATE_NEAREST)
	detail.save_png(OS.get_environment("HUD_SHOTS") + "/clearance.png")
	row.continue_button.emit_signal("pressed")
	yield(sec(0.2), "timeout")
	_check(row,"hold")
	get_tree().quit()
