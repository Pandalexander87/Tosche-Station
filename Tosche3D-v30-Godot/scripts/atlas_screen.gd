# Atlas screen: revealed regions with their colour, description and lore.
extends Control

const Atlas := preload("res://scripts/atlas.gd")
const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "World Atlas")
	var regions := Atlas.load_data()
	var shown := Atlas.state(Game.cleared, regions)
	var lore_count := 0
	for r in regions:
		lore_count += r.lore.size()
	var found := 0
	for r in shown:
		found += r.lore.size()
	UI.text(list, "%d of %d regions and %d of %d lore entries revealed. Clear Normal stages to reveal more." % [
		shown.size(), regions.size(), found, lore_count], 15, Color("9aa4b8"))
	for r in shown:
		var head := HBoxContainer.new()
		var swatch := ColorRect.new()
		swatch.color = Color(r.colour)
		swatch.custom_minimum_size = Vector2(24, 24)
		head.add_child(swatch)
		UI.text(head, "  " + r.name, 22)
		list.add_child(head)
		UI.text(list, r.description, 15, Color("c8d0e0"), 860)
		for l in r.lore:
			UI.text(list, "• " + l.text, 15, Color("f2c94c"), 860)
	UI.back_button(list)
