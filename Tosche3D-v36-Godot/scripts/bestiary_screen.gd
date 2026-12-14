# Bestiary screen: one tab per enemy family.
extends Control

const Bestiary := preload("res://scripts/bestiary.gd")
const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "Bestiary")
	var entries := Bestiary.load_list()
	var errors := Bestiary.validate(entries)
	if not errors.is_empty():
		UI.text(list, "\n".join(errors), 16, Color("eb5757"), 800)
		UI.back_button(list)
		return
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(900, 520)
	list.add_child(tabs)
	for family in Bestiary.families(entries):
		var column := VBoxContainer.new()
		column.name = family
		column.add_theme_constant_override("separation", 10)
		tabs.add_child(column)
		for e in Bestiary.by_family(entries, family):
			UI.text(column, "%s  (%s)" % [e.name, e.role], 20)
			UI.text(column, e.description, 15, Color("c8d0e0"), 880)
			UI.text(column, "Passive: %s" % e.passive, 15, Color("f2c94c"), 880)
			UI.text(column, "Health x%s   Speed x%s   Attack x%s   Protection x%s" % [
				e.hp, e.speed, e.attack, e.protection], 14, Color("9aa4b8"))
	UI.back_button(list)
