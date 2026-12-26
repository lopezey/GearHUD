extends "res://SoupModOptions/ModOptions.gd"

const Art = preload("res://GearHUD/Art.gd")
const OwnBars = preload("res://GearHUD/OwnBars.gd")
const Section = preload("res://GearHUD/Section.gd")
const OrderedMenu = preload("res://GearHUD/OrderedMenu.gd")
const LookPreset = preload("res://GearHUD/LookPreset.gd")


func _ready():
	var page = generate_menu("GearHUD", "Gear HUD")

	var preset = null
	if Art.available():
		preset = LookPreset.new()
		page.add_child(preset)
		preset.setup(page)

	page.add_string_single(Section.KEY, "").visible = false
	Section.new().setup(page, "hdr_screens", "Screens & Compatibility")
	page.add_bool("character_select", "Character select screen", true)
	var cs_style = page._create_generic(OrderedMenu, "character_select_style", "Character select style", 0)
	cs_style.order = [0, 3, 1, 2, 4]
	page._add_to_list("character_select_style", cs_style)
	cs_style.connect("option_changed", page, "option_changed")
	cs_style.add_item("Strive")
	cs_style.add_item("Strive (Alt)")
	cs_style.add_item("GGXX Wheel")
	cs_style.add_item("Xrd Rev 2")
	cs_style.add_item("Ultimax")
	page.add_bool("portrait_names", "Names on character select portraits", true)
	page.add_bool("callouts_with_styles", "Keep callouts with other HUD styles", true)
	page.add_bool("restore_fighter_hud", "Restore all custom fighter health bars", false)
	page.add_string_single(OwnBars.KEY, "").visible = false
	var picker = OwnBars.new()
	picker.page = page
	page.get_node("OptionList").add_child(picker)
	page.connect("menu_opened", picker, "fill")

	if Art.available():
		Section.new().setup(page, "hdr_look", "Look")
		var text_font = page.add_dropdown_menu("text_font", "Text font", 0)
		text_font.add_item("Game font")
		text_font.add_item("Guilty Gear Strive")
		var hud_art = page.add_dropdown_menu("hud_art", "HUD art", 0)
		hud_art.add_item("GG Hustle")
		hud_art.add_item("Guilty Gear Strive")
		var voice = page.add_dropdown_menu("voice", "Announcer voice", 0)
		voice.add_item("With Strive HUD art")
		voice.add_item("Always")
		voice.add_item("Replays only")
		voice.add_item("Off")

	Section.new().setup(page, "hdr_moments", "Match Callouts")
	page.add_bool("round_start", "Round start (Versus / DUEL 1)", true)
	var replay_intro = page.add_dropdown_menu("replay_intro", "Replay intro", 0)
	replay_intro.add_item("Full")
	replay_intro.add_item("Short (no wait)")
	replay_intro.add_item("Off")
	page.add_bool("counter", "COUNTER!", true)
	var counter_size = page.add_dropdown_menu("counter_size", "COUNTER! size", 0)
	counter_size.add_item("By how hard it hits")
	counter_size.add_item("Always big")
	counter_size.add_item("Always small")
	page.add_bool("counter_zoom", "Zoom and freeze on big counters (replays only)", true)
	var flash = page.add_number_slider("counter_flash", "COUNTER! flash brightness (%)", 100, {"min_value": 0, "max_value": 100})
	flash.slider.scrollable = false
	page.add_bool("ko", "KO (SLASH!)", true)
	var ko_delay = page.add_number_slider("ko_delay", "KO (SLASH!) delay (seconds)", 0,
		{"min_value": 0, "max_value": 3, "step": 0.1, "rounded": false})
	ko_delay.slider.scrollable = false
	page.add_bool("super", "SUPER", true)
	page.add_bool("burst", "BURST!", true)
	page.add_bool("parry", "PARRY", true)
	page.add_bool("punish", "PUNISH", true)
	page.add_bool("reversal", "REVERSAL", true)
	page.add_bool("cancel", "FREE CANCEL", true)
	page.add_bool("whiff", "WHIFF", true)

	Section.new().setup(page, "hdr_hud", "HUD & Controls")
	var super_position = page.add_dropdown_menu("super_position", "Super meter position", 0)
	super_position.add_item("Bottom of screen")
	super_position.add_item("Under health bar")
	super_position.add_item("Same as the base game")
	page.add_bool("predicted_damage", "Damage number in the move preview", true)
	page.add_bool("lethal", "LETHAL! warning on predicted kills", true)
	if ResourceLoader.exists("res://lethalindicator/LethalIndicator.tscn"):
		var lethal_from = page.add_dropdown_menu("lethal_from", "LETHAL! style", 1)
		lethal_from.add_item("Gear HUD")
		lethal_from.add_item("Lethal Indicator mod")
	var combo_show = page.add_dropdown_menu("combo_show", "Show combo counter", 0)
	combo_show.add_item("Always")
	combo_show.add_item("Always + replays with HUD off")
	combo_show.add_item("Replays only, even with HUD off")
	var combo_style = page.add_dropdown_menu("combo_style", "Combo counter style", 1)
	combo_style.add_item("Classic")
	combo_style.add_item("Strive")
	if Art.available():
		page.add_bool("combo_words", "Words on Strive combo numbers", true)
	var combo_scale = page.add_dropdown_menu("combo_scale", "Strive combo scaling", 0)
	combo_scale.add_item("Always")
	combo_scale.add_item("Replays only")
	combo_scale.add_item("Off")
	var popup_style = page.add_dropdown_menu("popup_style", "Side pop-up style", 0)
	popup_style.add_item("Outlined text")
	popup_style.add_item("Compact bands")
	page.add_bool("advantage", "Frame advantage banner", true)
	page.add_bool("last_moves", "Last move nameplates", true)

	if preset != null:
		preset.watch()
	add_menu(page)
