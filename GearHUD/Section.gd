extends "res://SoupModOptions/OptionTypes/ModOptionObject.gd"

const KEY = "folded_sections"

var page = null
var _bar: Button
var _hint: Label
var _folded = []


func _init() -> void:
	ignore = true


func setup(new_page, key: String, title: String) -> void:
	page = new_page
	name = key
	internal_name = key
	display_name = title
	page.get_node("OptionList").add_child(self)
	page.connect("menu_opened", self, "refresh")


func _build() -> void:
	_bar = Button.new()
	_bar.flat = true
	_bar.text = "--- %s ---" % display_name
	_bar.size_flags_horizontal = SIZE_EXPAND_FILL
	_bar.mouse_filter = MOUSE_FILTER_PASS
	_bar.connect("pressed", self, "_flip")
	add_child(_bar)
	_hint = Label.new()
	_hint.align = Label.ALIGN_RIGHT
	_hint.valign = Label.VALIGN_CENTER
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	_bar.add_child(_hint)
	_hint.set_anchors_and_margins_preset(PRESET_WIDE)
	_hint.margin_right = -4
	_show()


func folded() -> bool:
	return not _folded.empty()


func _show() -> void:
	_hint.text = "Show" if folded() else "Hide"


func _saved() -> Array:
	var list = parse_json(page.current_values.get(KEY, ""))
	return list if list is Array else []


func refresh() -> void:
	_fold(name in _saved())


func _flip() -> void:
	_fold(not folded())
	var list = _saved()
	list.erase(name)
	if folded():
		list.append(name)
	var text = to_json(list)
	page.set_option(KEY, text)
	page.option_changed(KEY, text)


func _fold(on: bool) -> void:
	if on == folded():
		return
	if on:
		var rows = get_parent().get_children()
		for i in range(get_index() + 1, rows.size()):
			if rows[i].get_script() == get_script():
				break
			if rows[i].visible:
				rows[i].visible = false
				_folded.append(rows[i])
	else:
		for row in _folded:
			row.visible = true
		_folded.clear()
	_show()
