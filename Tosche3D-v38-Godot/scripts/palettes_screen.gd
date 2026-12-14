# Palettes screen: pick each hero's colours. Cosmetic only.
extends Control

const UI := preload("res://scripts/ui.gd")


func _ready() -> void:
	var list := UI.page(self, "Hero Palettes")
	UI.text(list, "Colours only; they don't change battles. More open at hero level 5 and 10.", 15, Color("9aa4b8"))
	for hero in Game.hero_ids():
		UI.text(list, "%s (Lv %d)" % [Game.hero_name(hero), Game.level_of(hero)], 20)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var current := Game.current_palette(hero)
		for p in Game.palettes_for(hero):
			var cell := VBoxContainer.new()
			var swatches := HBoxContainer.new()
			for c in [p.primary, p.accent]:
				var sw := ColorRect.new()
				sw.color = Color(c)
				sw.custom_minimum_size = Vector2(40, 24)
				swatches.add_child(sw)
			cell.add_child(swatches)
			var b := Button.new()
			b.custom_minimum_size = Vector2(170, 0)
			if not p.unlocked:
				b.text = "%s (Lv %d)" % [p.name, p.unlock_level]
				b.disabled = true
			elif p.id == current.get("id", ""):
				b.text = "%s ✓" % p.name
			else:
				b.text = p.name
				b.pressed.connect(func():
					Game.equip_palette(hero, p.id)
					get_tree().reload_current_scene())
			cell.add_child(b)
			row.add_child(cell)
	UI.back_button(list)
