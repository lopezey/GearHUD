extends "res://SoupModOptions/OptionTypes/OptionButtonOption.gd"

var order = []


func option_changed(line):
	.option_changed(order[line] if line < order.size() else line)


func set_value(value):
	current_value = value
	optionbutton.selected = int(max(0, order.find(int(value)))) if not order.empty() else int(value)
