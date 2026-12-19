func same_settings(panel,before):
	var now=panel.get_data()
	for key in before:
		if now.get(key)!=before[key]:
			print("CHK changed ",key," ",before[key]," -> ",now.get(key))
			return false
	return now.size()==before.size()

func trace_ev(e,button):
	if e is InputEventMouseButton:
		print("CHK mouse ",button.name," ",e.pressed," ",e.position," ",button.disabled)

func click_at(point):
	point = point * OS.window_size / Vector2(640,360)
	var move = InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	Input.parse_input_event(move)
	yield(get_tree(),"idle_frame")
	for down in [true,false]:
		var e = InputEventMouseButton.new()
		e.position = point
		e.global_position = point
		e.button_index = BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		yield(get_tree(),"idle_frame")

func run():
	yield(sec(2.5),"timeout")
	main=get_node("/root/Main")
	main._on_game_started(true)
	yield(sec(2.0),"timeout")
	var css=main.get_node("%CharacterSelect")
	var opt=main.get_node("ModOptions").menu.menus["GearHUD"]
	print("CHK default ",opt.current_values.get("character_select")," count ",css.bttContainer.get_child_count()," yos ",css.has_method("_cc_build"))
	yield(shot("cs_idle"),"completed")
	# Exercise a second page with UI-only fixtures, without loading any other mod.
	var fixtures=[]
	if css.bttContainer.get_child_count()==5:
		for j in range(25):
			var b=Button.new()
			b.text="Test "+str(j+1)
			b.rect_min_size=Vector2(72,40)
			css.bttContainer.add_child(b)
			fixtures.append(b)
	yield(sec(0.3),"timeout")
	var skin=css.get_node("GearSelect")
	if skin.pages>1:
		yield(click_at(Vector2(380,202)),"completed")
		yield(sec(0.2),"timeout")
		print("CHK page 2 ",skin.page==1)
		yield(shot("cs_page2"),"completed")
		yield(click_at(Vector2(250,202)),"completed")
		yield(sec(0.2),"timeout")
		print("CHK page 1 ",skin.page==0)
		var wheel=InputEventMouseButton.new()
		wheel.position=Vector2(320,240)*OS.window_size/Vector2(640,360)
		wheel.button_index=BUTTON_WHEEL_DOWN
		wheel.pressed=true
		Input.parse_input_event(wheel)
		yield(sec(0.2),"timeout")
		print("CHK wheel ",skin.page==1)
		css.searchBar.line_edit.text="Ninja"
		yield(sec(0.2),"timeout")
		print("CHK search ",skin.cards.size()==1 and skin.page==0)
		css.searchBar.clear_search()
	for b in fixtures:
		css.bttContainer.remove_child(b)
		b.queue_free()
	yield(sec(0.25),"timeout")
	for idx in [0,2]:
		var button=css.bttContainer.get_child(idx)
		button.connect("gui_input",self,"trace_ev",[button])
		print("CHK button ", button.name," ",button.rect_global_position," ",button.rect_scale)
		yield(click_at(button.rect_global_position+Vector2(26,15)),"completed")
		yield(sec(1.1),"timeout")
		print("CHK selected ",css.selected_characters," ",button.rect_global_position," ",button.is_hovered())
		if css.selected_characters.get(1 if idx==0 else 2)==null:
			print("CHK FAIL click missed ",button.name)
			get_tree().quit(1)
			return
		yield(shot("cs"+str(idx)),"completed")
	print("CHK go ",css.go_button.disabled)
	var rules=skin._rules
	var panel=css.game_settings_panel_container
	var before=panel.get_data().duplicate(true)
	yield(shot("rules_live"),"completed")
	yield(click_at(Vector2(398,24)),"completed")
	yield(sec(0.2),"timeout")
	print("CHK increment ",panel.get_data().game_length==before.game_length+1)
	yield(click_at(Vector2(398,31)),"completed")
	yield(sec(0.2),"timeout")
	print("CHK decrement ",same_settings(panel,before))
	yield(click_at(Vector2(403,11)),"completed")
	yield(sec(0.25),"timeout")
	print("CHK compact ",rules.compact," same ",same_settings(panel,before))
	yield(shot("rules_small"),"completed")
	yield(click_at(Vector2(403,11)),"completed")
	yield(sec(0.25),"timeout")
	print("CHK expanded ",not rules.compact," same ",same_settings(panel,before))
	rules.scroll.scroll_vertical=1000
	yield(sec(0.2),"timeout")
	yield(shot("rules_scroll"),"completed")
	rules.scroll.scroll_vertical=0
	opt.set_option("character_select",false)
	yield(sec(0.3),"timeout")
	yield(shot("cs_off"),"completed")
	opt.set_option("character_select",true)
	yield(sec(0.3),"timeout")
	yield(shot("cs_back"),"completed")
	get_tree().quit()
