func _set(key,value):
	var page = main.get_node("ModOptions").menu.menus["GearHUD"]
	page.set_option(key,value)
	page.refresh_values()

func run():
	while get_node_or_null("/root/Main")==null:
		yield(get_tree(),"idle_frame")
	yield(sec(2),"timeout")
	var state = boot("Mutant","Cowboy",{"char_distance":165,"starting_meter":"2.0"})
	yield(sec(2.36),"timeout")
	yield(shot("intro_a"),"completed")
	yield(sec(0.50),"timeout")
	yield(shot("intro_b"),"completed")
	if state.is_valid(true):
		yield(state,"completed")
	yield(sec(0.65),"timeout")
	var row = main.get_node("%P1ActionButtons")
	var hud = main.get_node("HudLayer/HudLayer/GearHud")
	var di = row.get_node("%DI")
	var ex = row.fighter_extra
	var keys = ["last_moves","advantage","round_start","di_wheel","fighter_controls"]
	print("CHK ",main.get_node("ModOptions").menu.menus["GearHUD"].current_values)
	for mode in [0,1]:
		_set("action_style",mode)
		yield(sec(0.25),"timeout")
		yield(shot("live_mutant_"+str(mode)),"completed")
		print("CHK di panel=",di.panel.self_modulate.a," juke=",ex.get_node("%JukeButton").self_modulate.a," last=",row.get_node("%LastMoveTexture").modulate.a)
	_set("action_style",0)
	for k in keys:
		_set(k,false)
	yield(sec(0.15),"timeout")
	yield(shot("toggle_off"),"completed")
	print("CHK off di panel=",di.panel.self_modulate.a," juke=",ex.get_node("%JukeButton").self_modulate.a," last=",row.get_node("%LastMoveTexture").modulate.a)
	for k in keys:
		_set(k,true)
	yield(sec(0.2),"timeout")
	yield(key(KEY_F2),"completed")
	yield(sec(0.1),"timeout")
	yield(shot("toggle_vanilla"),"completed")
	yield(key(KEY_F2),"completed")
	yield(sec(0.2),"timeout")
	yield(shot("toggle_on"),"completed")
	var adapter
	for c in main.get_children():
		if c.get_script() == load("res://GearHUD/Adapter.gd"):
			adapter = c
	for style in [0,1]:
		_set("popup_style",style)
		adapter.popup(1,"cancel")
		adapter.popup(2,"super","1000 CUTS","LV.3 SUPER")
		yield(sec(0.4),"timeout")
		yield(shot("side_"+str(style)),"completed")
		yield(sec(0.52),"timeout")
		print("CHK held ",style," both=",hud.get_node("Popup1").visible and hud.get_node("Popup2").visible)
		yield(sec(0.45),"timeout")
		print("CHK short gone, super held ",not hud.get_node("Popup1").visible," ",hud.get_node("Popup2").visible)
		yield(sec(0.4),"timeout")
		print("CHK super gone ",not hud.get_node("Popup2").visible)
	_set("popup_style",0)
	_set("round_start",false)
	var second = boot("Ninja","Cowboy",{"char_distance":20})
	yield(sec(2.5),"timeout")
	print("CHK intro off ",not main.game.has_node("GearRoundStart"))
	if second.is_valid(true):
		yield(second,"completed")
	_set("round_start",true)
	get_tree().quit()
