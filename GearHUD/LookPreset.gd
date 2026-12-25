extends Node
# The "Look preset" menu: one pick sets every setting that is about style. Switches that
# turn something on or off are left alone, and any setting can still be changed after.

const KEY = "look_preset"
const NAMES = ["Custom", "GG Hustle", "Guilty Gear Strive"]
const SETS = [
	{},
	{"text_font": 0, "hud_art": 0, "voice": 0, "combo_style": 0, "super_position": 2},
	{"text_font": 1, "hud_art": 1, "voice": 0, "combo_style": 1, "combo_scale": 0, "super_position": 0,
		"counter_size": 0, "popup_style": 0, "character_select_style": 0},
]

var page = null


func setup(new_page) -> void:
	page = new_page
	var menu = page.add_dropdown_menu(KEY, "Look preset", 0)
	for title in NAMES:
		menu.add_item(title)
	menu.connect("option_changed", self, "_on_picked")
	page.connect("menu_opened", self, "refresh")


# Runs once the rest of the page exists. Changing one of the settings by hand updates the menu.
func watch() -> void:
	for key in SETS[2]:
		page.get_node("OptionList/" + key).connect("option_changed", self, "_on_changed")


func _on_picked(_key, pick) -> void:
	for key in SETS[pick]:
		page.set_option(key, SETS[pick][key])
		page.option_changed(key, SETS[pick][key])
	refresh()


func _on_changed(_key, _value) -> void:
	refresh()


# Shows the preset the settings add up to, or Custom.
func refresh() -> void:
	var now = 0
	for i in range(1, SETS.size()):
		var same = true
		for key in SETS[i]:
			same = same and int(page.nodes[key].current_value) == SETS[i][key]
		if same:
			now = i
	page.set_option(KEY, now)
	page.option_changed(KEY, now)
