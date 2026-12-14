# Stage list. Cleared stages show a tick; the next one is open; the rest are locked.
# Difficulty buttons along the top switch between Normal, Hard and Nightmare.
extends Control

const T := preload("res://scripts/strings.gd")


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
	title.text = T.t("campaign.title")
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)

	# Other screens.
	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(nav)
	for screen in [["nav.trials", "res://trials.tscn"], ["nav.bestiary", "res://bestiary.tscn"], ["nav.atlas", "res://atlas.tscn"], ["nav.palettes", "res://palettes.tscn"], ["nav.history", "res://history.tscn"], ["nav.inbox", "res://inbox.tscn"], ["nav.camp", "res://camp.tscn"], ["nav.season", "res://season.tscn"], ["nav.guild", "res://guild.tscn"], ["nav.saveDoctor", "res://save_doctor.tscn"]]:
		var b := Button.new()
		b.text = T.t(screen[0])
		b.pressed.connect(func(): get_tree().change_scene_to_file(screen[1]))
		nav.add_child(b)

	# Hero levels.
	var heroes := Label.new()
	heroes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heroes.add_theme_color_override("font_color", Color("c8d0e0"))
	var lines: Array = []
	var names := {}
	for row in load("res://scripts/battle_rules.gd").load_csv("res://data/units.csv"):
		names[row.id] = row.name
	for id in Game.hero_ids():
		var next: int = Game.xp_to_next(id)
		lines.append(T.t("campaign.heroLine", {"name": names[id], "level": Game.level_of(id),
			"next": T.t("campaign.maxLevel") if next < 0 else T.t("campaign.xpToNext", {"xp": next})}))
	heroes.text = "\n".join(lines)
	list.add_child(heroes)

	# Difficulty modes. A mode stays locked until every stage is cleared in the one before.
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(mode_row)
	for row in Game.modes:
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = row.id == Game.mode
		b.disabled = not Game.is_mode_unlocked(row.id)
		b.text = row.name if not b.disabled else T.t("campaign.modeLocked", {"mode": row.name, "after": Game.mode_row(row.unlock_after).name})
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(_pick_mode.bind(row.id))
		mode_row.add_child(b)

	for i in Game.stages.size():
		var stage: Dictionary = Game.stages[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(480, 48)
		button.add_theme_font_size_override("font_size", 20)
		var status := T.t("campaign.cleared") if i < Game.cleared_in(Game.mode) else ("" if Game.is_unlocked(i) else T.t("campaign.locked"))
		button.text = T.t("campaign.stage", {"status": status, "id": stage.id, "name": stage.name,
			"count": stage.enemies.size(), "xp": Game.stage_xp(i)})
		button.disabled = not Game.is_unlocked(i)
		button.pressed.connect(_play.bind(i))
		list.add_child(button)


func _pick_mode(id: String) -> void:
	Game.set_mode(id)
	get_tree().reload_current_scene()


func _play(index: int) -> void:
	Game.selected = index
	Game.battle = {"kind": "stage"}
	get_tree().change_scene_to_file("res://battle.tscn")
