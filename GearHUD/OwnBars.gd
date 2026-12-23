extends "res://SoupModOptions/OptionTypes/ModOptionObject.gd"
# The list of modded characters in Mod Options. A ticked character keeps the health bar it
# brings, whatever the setting above it says. The ticks are saved as one hidden text option,
# so a character that is not installed right now keeps its tick.

const KEY = "own_bars"

var page = null
var _toggle: CheckButton
var _hint: Label
var _rows: VBoxContainer
var _empty: Label
var _search: LineEdit
var _titles = {}  # character name -> name on the character select


# `saved` is a JSON list of character names, as shown on the character select.
static func names(saved) -> Array:
	var list = parse_json(saved) if saved is String and saved != "" else null
	return list if list is Array else []


static func has(saved, character: String) -> bool:
	return character != "" and character in names(saved)


func _init() -> void:
	internal_name = "own_bars_picker"
	ignore = true  # not a setting itself


func _build() -> void:
	var box = VBoxContainer.new()
	add_child(box)
	_toggle = CheckButton.new()
	_toggle.mouse_filter = MOUSE_FILTER_PASS
	_toggle.connect("toggled", self, "_open")
	# It only folds the list, so it must not look like an on/off setting.
	var blank = ImageTexture.new()
	for icon in ["on", "off", "on_disabled", "off_disabled"]:
		_toggle.add_icon_override(icon, blank)
	box.add_child(_toggle)
	_hint = Label.new()
	_hint.text = "Show"
	_hint.align = Label.ALIGN_RIGHT
	_hint.valign = Label.VALIGN_CENTER
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_toggle.add_child(_hint)
	_hint.set_anchors_and_margins_preset(PRESET_WIDE)
	_hint.margin_right = -4
	_rows = VBoxContainer.new()
	_rows.visible = false
	box.add_child(_rows)
	_search = LineEdit.new()
	_search.placeholder_text = "Search characters"
	_search.clear_button_enabled = true
	_search.connect("text_changed", self, "_filter")
	_rows.add_child(_search)
	_empty = Label.new()
	_empty.align = Label.ALIGN_CENTER
	_rows.add_child(_empty)
	_count()


func _open(on: bool) -> void:
	_rows.visible = on
	_hint.text = "Hide" if on else "Show"
	if on:
		fill()


func _saved():
	return page.current_values.get(KEY, "") if page != null else ""


func _count() -> void:
	var picked = names(_saved()).size()
	_toggle.text = "Characters that keep their own bar" + (" (%d)" % picked if picked > 0 else "")


func fill() -> void:
	var picked = names(_saved())
	var found = {}
	for name in picked:
		found[name] = name
	var css = get_node_or_null("/root/Main/%CharacterSelect")
	var shared = get_node_or_null("/root/Global")
	if css != null and css.get("name_to_index") is Dictionary:
		for raw in css.name_to_index:
			# The character select can show a different name than the match does.
			var name = str(shared.character_display_name(raw)).strip_edges()
			var index = css.name_to_index[raw]
			var entry = css.charList[index] if index < css.charList.size() else []
			var title = str(entry[2]).strip_edges() if entry.size() > 2 else ""
			found[name] = title if title != "" else name
	found.erase("")
	var sorted = found.keys()
	_titles = found
	sorted.sort_custom(self, "_by_name")
	for row in _rows.get_children():
		if row != _empty and row != _search:
			_rows.remove_child(row)
			row.queue_free()
	for name in sorted:
		var row = CheckButton.new()
		row.text = "   " + found[name]
		row.set_meta("character", name)
		row.pressed = name in picked
		row.mouse_filter = MOUSE_FILTER_PASS
		row.connect("toggled", self, "_pick", [name])
		_rows.add_child(row)
	_filter(_search.text)
	_count()


# Matches either name a character goes by.
func _filter(text: String) -> void:
	text = text.strip_edges()
	var shown = 0
	for row in _rows.get_children():
		if row.has_meta("character"):
			row.visible = text == "" or row.text.findn(text) >= 0 or row.get_meta("character").findn(text) >= 0
			shown += int(row.visible)
	_search.visible = not _titles.empty()
	_empty.visible = shown == 0
	_empty.text = "Open the character select once to list your characters." if _titles.empty() else "No characters found."


func _by_name(a: String, b: String) -> bool:
	return _titles[a].nocasecmp_to(_titles[b]) < 0


func _pick(on: bool, name: String) -> void:
	var picked = names(_saved())
	picked.erase(name)
	if on:
		picked.append(name)
	var text = to_json(picked)
	page.set_option(KEY, text)
	page.option_changed(KEY, text)
	_count()
