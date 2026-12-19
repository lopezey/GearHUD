extends "res://SoupModOptions/ModOptions.gd"
# Adds a "Gear HUD" page to the game's Mod Options menu.


func _ready():
	var page = generate_menu("GearHUD", "Gear HUD")
	page.add_label("gear_hud_keys", "F1 hides every HUD, F2 swaps to the vanilla HUD")
	page.add_bool("counter", "COUNTER!", true)
	page.add_number_slider("counter_flash", "COUNTER! flash brightness (%)", 100, {"min_value": 0, "max_value": 100})
	page.add_bool("ko", "KO (SLASH!)", true)
	page.add_bool("super", "SUPER", true)
	page.add_bool("burst", "BURST!", true)
	page.add_bool("parry", "PARRY", true)
	page.add_bool("cancel", "FREE CANCEL", true)
	page.add_bool("whiff", "WHIFF", true)
	var combo_style = page.add_dropdown_menu("combo_style", "Combo counter style", 1)
	combo_style.add_item("Classic")
	combo_style.add_item("Strive")
	add_menu(page)
