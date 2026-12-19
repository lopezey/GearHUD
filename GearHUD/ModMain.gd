extends Node
# Starts the HUD. The loader needs this file's name to start with "modmain".

const Adapter = preload("res://GearHUD/Adapter.gd")
const Watcher = preload("res://GearHUD/Watcher.gd")

# F1 is the game's own "hide everything" key. This one swaps to the vanilla HUD.
const SWAP_KEY = KEY_F2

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
	if event.pressed and not event.echo and event.scancode == SWAP_KEY and is_instance_valid(_adapter):
		_adapter.enabled = not _adapter.enabled
