func click_at(point,key=BUTTON_LEFT):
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
		e.button_index = key
		e.pressed = down
		Input.parse_input_event(e)
		yield(get_tree(),"idle_frame")

func run():
	while get_node_or_null("/root/Main")==null:
		yield(get_tree(),"idle_frame")
	yield(sec(3.5),"timeout")
	print("CHK opening")
	main=get_node("/root/Main")
	main._on_game_started(true)
	yield(sec(2.0),"timeout")
	var css=main.get_node("%CharacterSelect")
	var opt=main.get_node("ModOptions").menu.menus["GearHUD"]
	print("CHK default ",opt.current_values.get("character_select")," count ",css.bttContainer.get_child_count()," yos ",css.has_method("_cc_build"))
	var skin=css.get_node("GearSelect")
	print("CHK roster ",skin.pages," ",skin.cards.size())
	yield(shot("compat_grid"),"completed")
	if skin.pages>1:
		yield(click_at(Vector2(490 if skin._other else 380,202)),"completed")
		yield(sec(0.25),"timeout")
		print("CHK page 2 ",skin.page==1)
		yield(shot("compat_page2"),"completed")
		if skin.pages>2:
			yield(click_at(Vector2(490 if skin._other else 380,202)),"completed")
			yield(sec(0.4),"timeout")
			print("CHK page 3 ",skin.page==2)
			yield(shot("compat_page3"),"completed")
		for back in range(skin.page):
			yield(click_at(Vector2(405 if skin._other else 250,202)),"completed")
			yield(sec(0.4),"timeout")
	if skin._other:
		yield(sec(0.4),"timeout")
		var first=skin.cards[0][0]
		for j in range(2):
			yield(click_at(first.rect_global_position+Vector2(20,15),BUTTON_RIGHT),"completed")
			yield(sec(0.25),"timeout")
			print("CHK favorite ",css._cc_is_favorite(first))
			if j==0:yield(shot("compat_favorite"),"completed")
		for j in range(4):
			yield(click_at(Vector2([345,214,285,155][j],204)),"completed")
			yield(sec(0.25),"timeout")
			print("CHK filter ",css._filter," ",skin.cards.size())
			if css._filter!=["modded","favorites","base","all"][j]:
				print("CHK FAIL filter")
			yield(shot("tab"+str(j)),"completed")
	var first_name=OS.get_environment("GEAR_TEST_P1")
	var second_name=OS.get_environment("GEAR_TEST_P2")
	if first_name.empty():first_name="Kirin"
	if second_name.empty():second_name="Umbra"
	for name_ in [first_name,second_name]:
		css.searchBar.line_edit.text=name_
		yield(sec(0.25),"timeout")
		if skin.cards.empty():
			print("CHK FAIL no button ",name_)
			get_tree().quit(1)
			return
		var b=skin.cards[0][0]
		print("CHK selecting ",b.name," result count ",skin.cards.size())
		yield(click_at(b.rect_global_position+Vector2(24,15)),"completed")
		yield(sec(0.55),"timeout")
		for tries in range(100):
			if not css.currentlyLoading:break
			yield(sec(0.1),"timeout")
		css.searchBar.clear_search()
		yield(sec(0.65),"timeout")
		print("CHK picks ",css.selected_characters)
	yield(shot("compat_picks"),"completed")
	if skin._other and first_name=="Kirin":
		yield(click_at(Vector2(82,67)),"completed")
		yield(sec(0.55),"timeout")
		print("CHK deselect ",css.selected_characters)
		if css.selected_characters[1]==null:
			css.searchBar.line_edit.text="Edda"
			yield(sec(0.3),"timeout")
			yield(click_at(skin.cards[0][0].rect_global_position+Vector2(26,15)),"completed")
			yield(sec(0.6),"timeout")
			for tries in range(150):
				if not css.currentlyLoading:break
				yield(sec(0.1),"timeout")
			css.searchBar.clear_search()
			yield(sec(0.7),"timeout")
	print("CHK ready ",not css.go_button.disabled)
	yield(shot("compat_changed"),"completed")
	if not css.go_button.disabled:
		yield(click_at(Vector2(320,344)),"completed")
		yield(sec(3.0),"timeout")
		print("CHK started ",is_instance_valid(main.game))
		yield(shot("compat_match"),"completed")
		var portrait=main.get_node("%P1Portrait")
		print("CHK fit ",portrait.stretch_mode," ",portrait.texture.get_size())
		yield(key(KEY_F2),"completed")
		yield(sec(0.2),"timeout")
		print("CHK vanilla ",portrait.stretch_mode)
		yield(key(KEY_F2),"completed")
		yield(sec(0.2),"timeout")
		print("CHK restored ",portrait.stretch_mode)
	get_tree().quit()
