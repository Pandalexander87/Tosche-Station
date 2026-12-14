# Small helpers shared by the menu screens.
extends RefCounted


# Dark background + a centred, scrollable column with a title. Returns the column.
static func page(owner: Control, title_text: String) -> VBoxContainer:
	var bg := ColorRect.new()
	bg.color = Color("1b2030")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	owner.add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	owner.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	center.add_child(list)
	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)
	return list


static func back_button(list: VBoxContainer, target := "res://stage_select.tscn") -> Button:
	var back := Button.new()
	back.text = "Back to campaign"
	back.pressed.connect(func(): list.get_tree().change_scene_to_file(target))
	list.add_child(back)
	return back


static func text(list: Container, value: String, size := 16, color := Color("dfe5f0"), width := 0.0) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if width > 0:
		label.custom_minimum_size = Vector2(width, 0)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(label)
	return label

