extends Node
# Starts the HUD. The loader needs this file's name to start with "modmain".

const Adapter = preload("res://GearHUD/Adapter.gd")
const Watcher = preload("res://GearHUD/Watcher.gd")

var _main = null
var _adapter = null


func _init(modLoader = ModLoader):
	modLoader.installScriptExtension("res://GearHUD/ModOptions.gd")


# The main scene is rebuilt after every trip to the menu, taking the HUD with it.
func _physics_process(_delta: float) -> void:
	var main = get_node_or_null("/root/Main")
	if main == null or main == _main or main.get_node_or_null("%HudLayer") == null:
		return
	_main = main
	_adapter = Adapter.new()
	main.add_child(_adapter)
	_adapter.start(main)
	var watcher = Watcher.new()
	watcher.adapter = _adapter
	main.add_child(watcher)


func _unhandled_key_input(event: InputEventKey) -> void:
	if event.pressed and not event.echo and event.scancode == KEY_F2 and is_instance_valid(_main):
		var mo = _main.get_node_or_null("ModOptions")
		if mo != null and mo.get("menu") != null and mo.menu.menus.has("GearHUD"):
			var vals = mo.menu.menus["GearHUD"].current_values
			vals["action_style"] = 1 if int(vals.get("action_style", 0)) == 0 else 0
