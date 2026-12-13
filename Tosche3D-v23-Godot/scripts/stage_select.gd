# Stage list. Cleared stages show a tick; the next one is open; the rest are locked.
extends Control


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1b2030")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	center.add_child(list)

	var title := Label.new()
	title.text = "Campaign"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)

	for i in Game.stages.size():
		var stage: Dictionary = Game.stages[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(420, 48)
		button.add_theme_font_size_override("font_size", 20)
		var status := "✓ " if i < Game.cleared else ("" if Game.is_unlocked(i) else "Locked: ")
		button.text = "%s%s. %s  (%d enemies)" % [status, stage.id, stage.name, stage.enemies.size()]
		button.disabled = not Game.is_unlocked(i)
		button.pressed.connect(_play.bind(i))
		list.add_child(button)


func _play(index: int) -> void:
	Game.selected = index
	get_tree().change_scene_to_file("res://battle.tscn")
