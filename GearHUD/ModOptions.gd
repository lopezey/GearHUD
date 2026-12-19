extends "res://SoupModOptions/ModOptions.gd"
# Adds a "Gear HUD" page to the game's Mod Options menu.


func _ready():
	var page = generate_menu("GearHUD", "Gear HUD")

	page.add_label("hdr_screens", "--- Screens & Compatibility ---")
	page.add_bool("character_select", "Character select screen", true)
	var cs_style = page.add_dropdown_menu("character_select_style", "Character select style", 0)
	cs_style.add_item("Strive")
	cs_style.add_item("GGXX Wheel")
	cs_style.add_item("Xrd Rev 2")
	page.add_bool("restore_fighter_hud", "Restore custom fighter health bars", false)

	page.add_label("hdr_moments", "--- Match Callouts ---")
	page.add_bool("round_start", "Round start (Versus / DUEL 1)", true)
	page.add_bool("counter", "COUNTER!", true)
	page.add_number_slider("counter_flash", "COUNTER! flash brightness (%)", 100, {"min_value": 0, "max_value": 100})
	page.add_bool("ko", "KO (SLASH!)", true)
	page.add_bool("super", "SUPER", true)
	page.add_bool("burst", "BURST!", true)
	page.add_bool("parry", "PARRY", true)
	page.add_bool("cancel", "FREE CANCEL", true)
	page.add_bool("whiff", "WHIFF", true)

	page.add_label("hdr_hud", "--- HUD & Controls ---")
	var combo_style = page.add_dropdown_menu("combo_style", "Combo counter style", 1)
	combo_style.add_item("Classic")
	combo_style.add_item("Strive")
	var popup_style = page.add_dropdown_menu("popup_style", "Side pop-up style", 0)
	popup_style.add_item("Outlined text")
	popup_style.add_item("Compact bands")
	var action_style = page.add_dropdown_menu("action_style", "Action selection style", 0)
	action_style.add_item("Gear")
	action_style.add_item("Roman Cancel")
	action_style.add_item("Vanilla")
	page.add_bool("advantage", "Frame advantage banner", true)
	page.add_bool("last_moves", "Last move nameplates", true)
	page.add_bool("di_wheel", "DI wheel", true)
	page.add_bool("fighter_controls", "Character-specific controls", true)

	add_menu(page)
